"""Interactive macOS bootstrap. --check reads metadata only."""
import argparse
import base64
import getpass
import json
import os
from pathlib import Path
import subprocess
import sys
import warnings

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
PLAIN = {
    'ASC_API_KEY_ID', 'ASC_API_ISSUER_ID', 'APPLE_CERTIFICATE_PASSWORD',
    'DEVELOPER_ID_PASSWORD', 'MSSTORE_TENANT_ID', 'MSSTORE_CLIENT_ID',
    'MSSTORE_SELLER_ID', 'MSSTORE_CERTIFICATE_PASSWORD',
}
PROMPT = object()
STEPS = {
    'ASC_API_KEY_ID': 'App Store Connect → Users and Access → Integrations → App Store Connect API → Team Keys. Use the Key ID beside the App Manager key.',
    'ASC_API_ISSUER_ID': 'Use the Issuer ID above the Team Keys list on the same App Store Connect API page.',
    'ASC_API_KEY_P8': 'Use the matching team key download (.p8). Apple allows one download. If lost, arrange a replacement App Manager key and update its Key ID too.',
    'APPLE_CERTIFICATE_BASE64': '''In Keychain Access → My Certificates, expand Apple Distribution and Mac Installer Distribution
(3rd Party Mac Developer Installer). Check both private keys are present.
Select both identities and export them together as one password-protected .p12.''',
    'APPLE_CERTIFICATE_PASSWORD': 'Use the export password of the combined Apple Distribution and Mac Installer P12.',
    'DEVELOPER_ID_P12_BASE64': '''In Keychain Access → My Certificates, expand Developer ID Application and check for its private key.
Export just this identity and key to a separate password-protected .p12.''',
    'DEVELOPER_ID_PASSWORD': 'Use the export password of the separate Developer ID Application P12.',
    'PLAY_STORE_SERVICE_ACCOUNT_JSON': '''Enable the Google Play Android Developer API in Google Cloud. In Play Console → Users and permissions,
invite the service account for this app with view and production release permissions.
In Cloud IAM → Service Accounts → Keys, use its private JSON key file.''',
    'ANDROID_KEYSTORE_BASE64': '''Use the existing upload keystore referenced by storeFile in Android key.properties.
Check the upload certificate SHA-256 in Play Console → App integrity and set ANDROID_UPLOAD_SHA256.''',
    'ANDROID_KEY_PROPERTIES': 'Select the existing Gradle key.properties containing keyAlias, keyPassword and storePassword. CI supplies its own storeFile.',
    'MSSTORE_TENANT_ID': 'Entra → App registrations → the app linked to Partner Center → Overview → Directory (tenant) ID.',
    'MSSTORE_CLIENT_ID': 'Use Application (client) ID on that same Overview page. Check the Partner Center association and Manager (Windows) role.',
    'MSSTORE_SELLER_ID': 'Partner Center → Account settings → Legal info → Developer tab → Seller ID.',
    'MSSTORE_CERTIFICATE_BASE64': '''Use the password-protected PFX containing the private key for the registered certificate.
If lost, register a new public certificate on the same Entra app registration under Certificates & secrets.
Keep the new private key in a PFX and update its password here too.''',
    'MSSTORE_CERTIFICATE_PASSWORD': 'Use the export password for the Entra certificate PFX.',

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
    return subprocess.run(['gh', *args], input=data, stdin=subprocess.DEVNULL if data is None else None,
                          stdout=subprocess.PIPE,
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


class InvalidLocations(ValueError):
    """Messages must never contain input data."""


def read_locations(file):
    # Check both the link and its target before opening anything. A linked
    # worktree has a .git file, a regular checkout has a .git directory.
    file = file.expanduser()
    resolved = file.resolve(strict=True)
    for candidate in (Path(os.path.abspath(file)), file.parent.resolve() / file.name, resolved):
        if any(os.path.lexists(parent / '.git') for parent in candidate.parents):
            raise InvalidLocations('Keep the locations file outside all Git checkouts.')
    if not resolved.is_file():
        raise InvalidLocations('Expected a regular locations file.')

    def mapping(pairs):
        result = {}
        for name, source in pairs:
            if name not in SECRETS or name in result:
                raise InvalidLocations('Unknown or duplicate secret name.')
            if (not isinstance(source, str) or not source.isprintable()
                    or not (source.startswith(('/', '~/')) or
                            (source.startswith('keychain:') and source[len('keychain:'):].strip()))):
                raise InvalidLocations('Expected an absolute path, ~/ path or keychain:SERVICE only.')
            result[name] = source
        return result

    locations = json.loads(resolved.read_text(encoding='utf-8'), object_pairs_hook=mapping)
    if not isinstance(locations, dict):
        raise InvalidLocations('Expected a JSON object of secret locations.')
    return locations


def hidden(prompt):
    # getpass otherwise falls back to reading echoed input on terminal errors.
    with warnings.catch_warnings():
        warnings.simplefilter('error', getpass.GetPassWarning)
        return getpass.getpass(prompt)


def locate(source):
    if not source:
        return None
    if source.startswith('keychain:'):
        service = source[len('keychain:'):]
        if not service:
            return None
        command = ['security', 'find-generic-password', '-s', service]
        result = subprocess.run(command, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
                                stderr=subprocess.DEVNULL)
        return command if result.returncode == 0 else None
    path = Path(source).expanduser()
    return path if path.is_file() and os.access(path, os.R_OK) and path.stat().st_size else None


def ask_location(name, check):
    can_type = name in PLAIN and not check
    options = 'file path, keychain:SERVICE' + (', type' if can_type else '')
    while True:
        source = hidden(f'{name} ({options}, ? for help, blank skips) ')
        if source == '?':
            print(STEPS[name])
        elif source == 'type' and can_type:
            return PROMPT
        else:
            return locate(source)


def upload(name, source):
    # Read just this value after confirmation. stdin is a pipe, including
    # for binary input. A failed Keychain prompt cannot erase a remote value.
    if source is PROMPT:
        if name not in PLAIN:
            raise ValueError('Only passwords and IDs can be typed')
        raw = hidden(f'{name} value (hidden, blank skips) ').encode()
        if not raw:
            return False
    elif isinstance(source, list):
        raw = subprocess.run(source + ['-w'], check=True, stdout=subprocess.PIPE,
                             stderr=subprocess.DEVNULL).stdout.rstrip(b'\n')
    else:
        raw = source.read_bytes()
    value = base64.b64encode(raw) if name.endswith('_BASE64') else raw.rstrip(b'\r\n')
    if not value or len(value) > 48 * 1024:
        raise ValueError('Empty value or too large for an environment secret')
    gh('secret', 'set', name, '--repo', REPO, '--env', ENV, data=value)
    return True


def setup(check, locations=None, prompt=False, skip_existing=False):
    exists, protected = protect(REPO, check)
    _, companion = protect(COMPANION, check)
    if not check and not protected:
        raise RuntimeError('No uploads without the verified main-only environment')
    remote = set()
    if exists:
        remote = set(gh('secret', 'list', '--repo', REPO, '--env', ENV,
                        '--json', 'name', '--jq', '.[].name').decode().splitlines())

    batch = locations is not None
    sources = {}
    for name in SECRETS:
        if skip_existing and name in remote:
            print(name, 'already set on GitHub')
            continue
        if batch:
            source = locate(locations.get(name))
            if prompt and not check and name in PLAIN and name not in locations and name not in remote:
                source = PROMPT
        elif name in remote and (check or not yes('Replace ' + name + '?')):
            source = None
        else:
            source = ask_location(name, check)
        status = 'hidden prompt' if source is PROMPT else 'found' if source else 'missing'
        if name in remote:
            status = 'already set on GitHub' + (f' ({status} locally)' if source else '')
        print(name, status)
        if source:
            sources[name] = source

    if not check and sources and (not batch or yes(f'Upload the listed sources to {REPO} / {ENV}?')):
        for name, source in sources.items():
            if batch and name in remote and not yes('Replace ' + name + '?'):
                continue
            if not batch and not yes('Upload ' + name + ' to ' + REPO + ' / ' + ENV + '?'):
                continue
            if not limited(*inspect(REPO)):
                raise RuntimeError('Environment changed')
            if upload(name, source):
                remote.add(name)
                print(name, 'set on GitHub')

    if check:
        print('Found locally and awaiting upload:', len(sources.keys() - remote))
    missing = [name for name in SECRETS if name not in remote and (not check or name not in sources)]
    print('Missing:', ', '.join(missing) or 'none')
    return 0 if protected and companion and remote.issuperset(SECRETS) else 1


def main():
    parser = argparse.ArgumentParser(prog='setup-github.sh', description=__doc__,
                                    formatter_class=argparse.RawDescriptionHelpFormatter,
                                    epilog='\n\n'.join(name + '\n' + STEPS[name] for name in SECRETS))
    parser.add_argument('--check', action='store_true', help='inspect metadata without making changes')
    parser.add_argument('--locations', type=Path, metavar='FILE', help='private JSON object outside Git')
    parser.add_argument('--prompt', action='store_true', help='type omitted passwords and IDs during batch upload')
    parser.add_argument('--skip-existing', action='store_true',
                        help='skip secrets already set on GitHub without asking to replace them')
    args = parser.parse_args()
    if args.prompt and (args.check or not args.locations):
        parser.error('--prompt requires --locations and an upload')
    if sys.platform != 'darwin' or (not sys.stdin.isatty() and not (args.check and args.locations)):
        sys.exit('Run on macOS. Uploads and interactive checks require a terminal.')
    try:
        locations = read_locations(args.locations) if args.locations else None
        return setup(args.check, locations, args.prompt, args.skip_existing)
    except InvalidLocations as error:
        sys.exit(str(error))
    except Exception as error:
        sys.exit('Setup stopped (' + type(error).__name__ + '). Check access and retry.')


if __name__ == '__main__':
    sys.exit(main())
