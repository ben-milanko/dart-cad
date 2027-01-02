"""Interactive macOS bootstrap. --check reads metadata only."""
import argparse
import base64
import getpass
import json
import os
from pathlib import Path
import subprocess
import sys

REPO = 'ben-milanko/dart-cad'
COMPANION = 'ben-milanko/dart-pdf'
ENV = 'storeflight-production'
SECRETS = (
    'STOREFLIGHT_DEPLOY_KEY', 'ASC_API_KEY_ID', 'ASC_API_ISSUER_ID', 'ASC_API_KEY_P8',
    'APPLE_CERTIFICATE_BASE64', 'APPLE_CERTIFICATE_PASSWORD', 'IOS_PROFILE_BASE64',
    'MAC_PROFILE_BASE64', 'DEVELOPER_ID_P12_BASE64', 'DEVELOPER_ID_PASSWORD',
    'ANDROID_KEYSTORE_BASE64', 'ANDROID_KEY_PROPERTIES', 'PLAY_STORE_SERVICE_ACCOUNT_JSON',
    'MSSTORE_TENANT_ID', 'MSSTORE_CLIENT_ID', 'MSSTORE_SELLER_ID', 'MSSTORE_CERTIFICATE_BASE64',
    'MSSTORE_CERTIFICATE_PASSWORD', 'SNAPCRAFT_STORE_CREDENTIALS', 'FIREBASE_HOSTING_JSON',
)
STEPS = {
    'STOREFLIGHT_DEPLOY_KEY': '''Create a dedicated Ed25519 key pair with ssh-keygen -t ed25519.
Choose a new permanent path outside the checkout, and no passphrase for CI.
On Storeflight → Settings → Deploy keys add only the .pub file, leaving write access OFF.
Select the private file here. Never reuse a personal key.''',
    'IOS_PROFILE_BASE64': '''Apple Developer → Profiles → + → App Store Connect → iOS.
Choose dev.milanko.dartcad and the Apple Distribution certificate in the P12. Download the profile.''',
    'MAC_PROFILE_BASE64': '''Apple Developer → Profiles → + → Mac App Store Connect.
Choose dev.milanko.dartcad and the matching Apple Distribution certificate. Download the profile.''',
    'SNAPCRAFT_STORE_CREDENTIALS': '''In a trusted shell with Snapcraft, choose a private permanent output path and run
snapcraft export-login --snaps=dartcad --channels=latest/stable --acls=package_access,package_push,package_release --expires=YYYY-MM-DD FILE
Replace the date and FILE first. Use the exported file directly.''',
    'FIREBASE_HOSTING_JSON': '''In Google Cloud IAM for dartcad-preview create a dedicated service account.
Grant Firebase Hosting Admin and the API Keys Viewer read permission needed by the CLI.
Create its JSON key in a private location outside the checkout. Do not use an Editor key.''',
}


def yes(prompt):
    return input(prompt + ' [type yes] ').strip() == 'yes'


def gh(*args, data=None):
    return subprocess.run(['gh', *args], input=data, stdout=subprocess.PIPE,
                          stderr=subprocess.DEVNULL, check=True).stdout


def api(path, method='GET', body=None):
    data = json.dumps(body).encode() if body is not None else None
    args = ['api', path, '--method', method]
    if data:
        args.extend(['--input', '-'])
    raw = gh(*args, data=data)
    return json.loads(raw) if raw else None


def inspect(repo):
    base = f'repos/{repo}/environments'
    names = gh('api', base + '?per_page=100', '--paginate', '--jq', '.environments[].name').decode().splitlines()
    if ENV not in names:
        return None, []
    item = api(base + '/' + ENV)
    policy = item['deployment_branch_policy']
    if not policy or not policy['custom_branch_policies']:
        return item, []
    rows = gh('api', base + '/' + ENV + '/deployment-branch-policies?per_page=100',
              '--paginate', '--jq', '.branch_policies[] | @json')
    return item, [json.loads(line) for line in rows.splitlines()]


def main_rule(row):
    return row['name'] == 'main' and row.get('type') == 'branch'


def limited(item, rows):
    return bool(item and item['deployment_branch_policy'] == {
        'protected_branches': False, 'custom_branch_policies': True}
        and len(rows) == 1 and main_rule(rows[0]))


def protect(repo, check):
    item, rows = inspect(repo)
    ok = limited(item, rows)
    print(repo, ENV, 'main only' if ok else 'NOT limited to main' if item else 'missing')
    if ok or check:
        return bool(item), ok
    if not yes(f'Create or restrict {repo} / {ENV} to branch main and remove all other branch/tag rules?'):
        return bool(item), False
    base = f'repos/{repo}/environments/{ENV}'
    if not rows:
        body = {'deployment_branch_policy': {'protected_branches': False, 'custom_branch_policies': True}}
        if item:
            # Preserve existing approval and timer settings across PUT.
            body['can_admins_bypass'] = item['can_admins_bypass']
            for rule in item['protection_rules']:
                if rule['type'] == 'required_reviewers':
                    body['reviewers'] = [dict(type=r['type'], id=r['reviewer']['id']) for r in rule['reviewers']]
                    body['prevent_self_review'] = rule['prevent_self_review']
                elif rule['type'] == 'wait_timer':
                    body['wait_timer'] = rule['wait_timer']
        api(base, 'PUT', body)
        _, rows = inspect(repo)
    policies = base + '/deployment-branch-policies'
    if not any(map(main_rule, rows)):
        api(policies, 'POST', dict(name='main', type='branch'))
    for row in rows:
        if not main_rule(row):
            api(policies + '/' + str(row['id']), 'DELETE')
    if not limited(*inspect(repo)):
        raise RuntimeError('Could not verify main-only deployment policy')
    print(repo, ENV, 'verified main only')
    return True, True


def locate(name):
    source = getpass.getpass(f'{name} file path or keychain:SERVICE (blank skips, hidden): ')
    if not source:
        return None
    if source.startswith('keychain:'):
        service = source[len('keychain:'):]
        if not service:
            return None
        command = ['security', 'find-generic-password', '-s', service]
        result = subprocess.run(command, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        return command if result.returncode == 0 else None
    path = Path(source).expanduser()
    return path if path.is_file() and os.access(path, os.R_OK) and path.stat().st_size else None


def upload(name, source):
    # Read just this value after confirmation. stdin is a pipe, including
    # for binary input. A failed Keychain prompt cannot erase a remote value.
    if isinstance(source, list):
        raw = subprocess.run(source + ['-w'], check=True, stdout=subprocess.PIPE,
                             stderr=subprocess.DEVNULL).stdout.rstrip(b'\n')
    else:
        raw = source.read_bytes()
    value = base64.b64encode(raw) if name.endswith('_BASE64') else raw.rstrip(b'\r\n')
    if not value or len(value) > 48 * 1024:
        raise ValueError('Empty value or too large for an environment secret')
    gh('secret', 'set', name, '--repo', REPO, '--env', ENV, data=value)


def setup(check):
    exists, protected = protect(REPO, check)
    _, companion = protect(COMPANION, check)
    if not check and not protected:
        raise RuntimeError('No uploads without the verified main-only environment')
    remote = set()
    if exists:
        remote = set(gh('secret', 'list', '--repo', REPO, '--env', ENV,
                        '--limit', '100', '--json', 'name', '--jq', '.[].name').decode().splitlines())
    complete = protected and companion
    for name in SECRETS:
        if name in remote:
            print(name, 'already set on GitHub')
            if check or not yes('Replace ' + name + '?'):
                continue
        if not check and name in STEPS and yes('Show one-time setup for ' + name + '?'):
            print(STEPS[name])
        source = locate(name)
        print(name, 'found' if source else 'missing')
        if source and not check and yes('Upload ' + name + ' to ' + REPO + ' / ' + ENV + '?'):
            if not limited(*inspect(REPO)):
                raise RuntimeError('Environment changed')
            upload(name, source)
            print(name, 'set on GitHub')
        elif name not in remote:
            complete = False
    return 0 if complete else 1


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true')
    args = parser.parse_args()
    if sys.platform != 'darwin' or not sys.stdin.isatty():
        sys.exit('Run interactively on macOS.')
    try:
        sys.exit(setup(args.check))
    except Exception as error:
        sys.exit('Setup stopped (' + type(error).__name__ + '). Check access and retry.')
