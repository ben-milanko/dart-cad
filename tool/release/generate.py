"""Project Storeflight ci init onto the manual workflow's release policy.

Use --upstream with ci init's output to regenerate. Forks can check the same
projection from the config alone, without checking out the private CLI.
"""
import argparse
import hashlib
from pathlib import Path
import re

import yaml

MARK = '  # Generated Storeflight jobs. See tool/release/generate.py.\n'
CHECKOUT = 'actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1'
BUILD = "inputs.mode != 'rehearsal'"
ACCESS = "inputs.mode != 'build'"
LANES = {
    'apple_ios': ('ios', 'apple', 'ios', 'Apple iOS'),
    'apple_macos': ('macos', 'apple', 'macos', 'Apple macOS'),
    'google_play': ('play', 'google_play', 'android', 'Google Play'),
    'microsoft_store': ('microsoft', 'microsoft_store', 'windows', 'Microsoft Store'),
    'snap': ('snap', 'snap', 'snap', 'Snap Store'),
}


def secret(name):
    return '${{ secrets.' + name + ' }}'


def lane(config, key, source):
    target, destination, platform, title = LANES[key]
    ci = config['ci']
    cli = ci['cli']
    credentials = config['profiles']['production']['destinations'][destination]['credentials']
    values = {}
    for ref in credentials.values():
        if not re.fullmatch('env:[A-Z0-9_]+', ref):
            raise ValueError('Use only environment references')
        name = ref[4:]
        values[name] = secret(name)
    checkout = {'repository': cli['repository'], 'ref': cli['ref'],
                'ssh-key': secret(cli['ssh_key_secret']), 'path': '.storeflight-cli'}
    if source:
        # Only retain the selected destination, CLI checkout, environment and
        # required credential bindings. Never copy the upstream state uploads.
        steps = {s.get('name'): s for s in source['steps']}
        upstream = steps['Check out Storeflight']['with']
        submit = steps['Submit to review']['run'].split()
        if (upstream != checkout or source['name'] != title or source['environment'] != ci['environment']
                or submit[submit.index('--destination') + 1] != destination
                or (destination == 'apple' and submit[submit.index('--platform') + 1] != platform)
                or any(source['env'][k] != v for k, v in values.items())):
            raise ValueError('Unexpected Storeflight workflow. Review the upstream changes.')
        checkout = upstream
        values = {k: source['env'][k] for k in values}
    steps = [
        {'uses': CHECKOUT, 'with': {'persist-credentials': False}},
        {'uses': 'subosito/flutter-action@65e5822761c45b7f5db6a348c78e39e77e3ff2dc',
         'with': {'channel': 'stable', 'flutter-version-file': '.fvmrc'}},
        {'if': BUILD, 'run': 'flutter pub get --enforce-lockfile'},
    ]
    env = {'VERSION': '${{ needs.guard.outputs.version }}'}
    runner = 'ubuntu-24.04'
    if destination == 'apple':
        runner = 'macos-15'
        env['DEVELOPER_DIR'] = '/Applications/Xcode_26.3.app/Contents/Developer'
        profile = 'IOS_PROFILE_BASE64' if platform == 'ios' else 'MAC_PROFILE_BASE64'
        steps.extend([
            {'uses': 'apple-actions/import-codesign-certs@288b8ec97b82c66b6f2a6baaf7acc8dfbcbe331c',
             'with': {'p12-file-base64': secret('APPLE_CERTIFICATE_BASE64'),
                      'p12-password': secret('APPLE_CERTIFICATE_PASSWORD')}},
            {'run': 'python3 tool/release/apple.py configure ' + platform,
             'env': {'PROFILE': secret(profile)}},
            {'if': BUILD, 'run': 'bash tool/release/apple.sh ' + platform + ' store'},
        ])
    elif platform == 'android':
        steps.append({'if': BUILD, 'run': 'bash tool/release/android.sh',
                      'env': {'ANDROID_KEYSTORE_BASE64': secret('ANDROID_KEYSTORE_BASE64'),
                              'ANDROID_KEY_PROPERTIES': secret('ANDROID_KEY_PROPERTIES'),
                              'UPLOAD_SHA256': '${{ vars.ANDROID_UPLOAD_SHA256 }}'}})
    elif platform == 'windows':
        runner = 'windows-2025'
        steps.extend([
            {'if': BUILD, 'run': './tool/release/msix.ps1'},
            {'if': ACCESS, 'uses': 'microsoft/microsoft-store-apppublisher@cc9910a8d59f2eb55cbb83df0a3800cf3b5300e0',
             'with': {'version': 'v0.4.5'}},
        ])
    else:
        steps += [{'run': 'sudo snap install snapcraft --classic'},
                  {'if': BUILD, 'run': 'bash tool/release/linux.sh snap'}]
    if platform != 'snap':
        steps += [{'if': ACCESS, 'uses': 'actions/setup-python@ece7cb06caefa5fff74198d8649806c4678c61a1',
                   'with': {'python-version': '3.12'}},
                  {'if': ACCESS, 'run': 'python -m pip install cryptography==46.0.3'}]
    steps.extend([
        {'if': ACCESS, 'uses': CHECKOUT, 'with': {**checkout, 'persist-credentials': False}},
        {'if': ACCESS, 'working-directory': '.storeflight-cli', 'run': 'dart pub get --enforce-lockfile'},
        {'if': ACCESS, 'run': f'python tool/release/store.py {destination} {platform}', 'env': values},
    ])
    return {'name': title, 'needs': 'guard',
            'if': f"needs.guard.result == 'success' && !cancelled() && needs.guard.outputs.{target} == 'true'",
            'runs-on': runner, 'environment': ci['environment'], 'timeout-minutes': 150,
            'env': env, 'steps': steps}


def generate(raw, upstream=None):
    config = yaml.safe_load(raw)
    if upstream and upstream.keys() != LANES.keys() | {'summary'}:
        raise ValueError('Unexpected Storeflight destinations')
    jobs = {key: lane(config, key, upstream[key] if upstream else None) for key in LANES}
    return ('  # storeflight.yaml SHA256 ' + hashlib.sha256(raw).hexdigest() + '\n' +
            ''.join('  ' + line + '\n' for line in yaml.safe_dump(
                jobs, sort_keys=False, width=160).splitlines()))


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--check', action='store_true')
    parser.add_argument('--upstream', type=Path)
    args = parser.parse_args()
    path = Path('.github/workflows/storeflight.yml')
    current = path.read_text()
    prefix, _ = current.split(MARK)
    jobs = yaml.safe_load(args.upstream.read_text())['jobs'] if args.upstream else None
    result = prefix + MARK + generate(Path('storeflight.yaml').read_bytes(), jobs)
    if args.check:
        if result != current:
            raise SystemExit('Regenerate the Storeflight jobs')
    elif args.upstream:
        path.write_text(result)
    else:
        parser.error('regeneration requires --upstream')
