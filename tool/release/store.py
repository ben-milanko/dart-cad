"""Run only the selected adapter. Provider output stays on the runner."""
import base64
import json
import os
from pathlib import Path
import subprocess
import sys
import time
import urllib.parse

import microsoft


def b64(raw):
    return base64.urlsafe_b64encode(raw).rstrip(b'=')


def jwt(header, claims, key):
    from cryptography.hazmat.primitives import hashes, serialization
    from cryptography.hazmat.primitives.asymmetric import ec, padding, utils
    body = b'.'.join(b64(json.dumps(x).encode()) for x in (header, claims))
    signer = serialization.load_pem_private_key(key.encode(), password=None)
    if header['alg'] == 'ES256':
        numbers = utils.decode_dss_signature(signer.sign(body, ec.ECDSA(hashes.SHA256())))
        signature = b''.join(n.to_bytes(32, 'big') for n in numbers)
    else:
        signature = signer.sign(body, padding.PKCS1v15(), hashes.SHA256())
    return (body + b'.' + b64(signature)).decode()


def check_apple(platform):
    env = os.environ
    now = int(time.time())
    token = jwt(dict(alg='ES256', kid=env['ASC_API_KEY_ID'], typ='JWT'),
                dict(iss=env['ASC_API_ISSUER_ID'], iat=now, exp=now+600, aud='appstoreconnect-v1'),
                env['ASC_API_KEY_P8'])
    params = {'filter[platform]': {'ios': 'IOS', 'macos': 'MAC_OS'}[platform],
              'filter[state]': 'READY_FOR_REVIEW,WAITING_FOR_REVIEW,IN_REVIEW,UNRESOLVED_ISSUES'}
    url = 'https://api.appstoreconnect.apple.com/v1/apps/6852973813/reviewSubmissions?'
    reviews = microsoft.request(url + urllib.parse.urlencode(params), headers={'Authorization': 'Bearer ' + token})
    links = reviews.get('links') if isinstance(reviews, dict) else None
    if not isinstance(links, dict) or not isinstance(links.get('self'), str) or not links['self']:
        raise microsoft.Refused('Invalid App Store review links')
    if reviews.get('data') != [] or links.get('next') is not None:
        raise microsoft.Refused('Cannot confirm an empty App Store review queue')


def check_play():
    # The built-in access check commits an unchanged track. Rehearsal must
    # never send changes for review, so read production in a disposable edit.
    service = json.loads(os.environ['PLAY_STORE_SERVICE_ACCOUNT_JSON'])
    now = int(time.time())
    url = 'https://oauth2.googleapis.com/token'
    assertion = jwt(dict(alg='RS256', typ='JWT'),
                    dict(iss=service['client_email'], aud=url, iat=now, exp=now+600,
                         scope='https://www.googleapis.com/auth/androidpublisher'),
                    service['private_key'])
    body = urllib.parse.urlencode({'grant_type': 'urn:ietf:params:oauth:grant-type:jwt-bearer',
                                   'assertion': assertion}).encode()
    token = microsoft.request(url, 'POST', body)['access_token']
    headers = {'Authorization': 'Bearer ' + token, 'Content-Type': 'application/json'}
    base = 'https://androidpublisher.googleapis.com/androidpublisher/v3/applications/dev.milanko.dartcad/edits'
    response = microsoft.request(base, 'POST', b'{}', headers)
    edit = response.get('id') if isinstance(response, dict) else None
    if not isinstance(edit, str) or not edit.strip() or edit in ('.', '..'):
        raise microsoft.Refused('Missing or invalid Play edit')
    url = base + '/' + urllib.parse.quote(edit, safe='')
    try:
        track = microsoft.request(url + '/tracks/production', headers=headers)
        if not isinstance(track, dict) or track.get('track') != 'production':
            raise microsoft.Refused('Unexpected Play track')
    finally:
        microsoft.request(url, 'DELETE', headers=headers)


def submit(destination, platform):
    rehearsal = os.environ['MODE'] == 'rehearsal'
    if os.environ['MODE'] not in ('release', 'rehearsal') or os.environ.get('GITHUB_ACTIONS') != 'true':
        raise microsoft.Refused('Unexpected invocation')
    if destination == 'apple':
        check_apple(platform)
    if destination == 'google_play' and rehearsal:
        check_play()
        return
    if destination == 'snap':
        # The text from "snapcraft revisions" omits the review state.
        subprocess.run(['snap', 'run', '--shell', 'snapcraft', '-c',
                        'exec "$SNAP/bin/python" tool/release/snap_review.py'],
                       check=True, capture_output=True)
    def stage():
        command = ['dart', '.storeflight-cli/bin/storeflight.dart', 'submit',
                   '--config', 'storeflight.yaml', '--profile', 'production',
                   '--destination', destination, '--platform', platform,
                   '--until', 'upload' if destination == 'microsoft_store' else 'review',
                   '--wait', '--yes']
        if rehearsal:
            command += ['--dry-run', '--validate-access']
        # Diagnostics can include signed blob URLs. Never publish state or logs.
        env = os.environ.copy()
        env.pop('GITHUB_STEP_SUMMARY', None)
        result = subprocess.run(command, env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        if result.returncode:
            raise microsoft.Refused(f'Storeflight exited {result.returncode}. Inspect the store before retrying.')

    if destination == 'microsoft_store':
        version = os.environ['VERSION']
        notes = Path(f'app/release-notes/{version}-stores.txt').read_text(encoding='utf8').strip()
        microsoft.publish(microsoft.store(), None if rehearsal else stage, version, notes)
    else:
        stage()


def failure(error):
    frame = error.__traceback__
    while frame.tb_next:
        frame = frame.tb_next
    location = Path(frame.tb_frame.f_code.co_filename).name
    return f'Store check or submission failed ({type(error).__name__} at {location}:{frame.tb_lineno}). Check before retrying.'


if __name__ == '__main__':
    try:
        submit(*sys.argv[1:])
    except microsoft.Refused as exc:
        sys.exit(str(exc))
    except Exception as exc:
        sys.exit(failure(exc))
