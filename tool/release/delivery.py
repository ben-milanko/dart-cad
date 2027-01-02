"""Publish the complete download set and coordinate tag-bound pub.dev dispatches."""
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import time
from urllib.error import HTTPError
from urllib.request import urlopen

from guard import guard

REPO = 'repos/ben-milanko/dart-cad'
FILES = ('windows-x64-setup.exe', 'windows-x64.zip', 'linux-x64.tar.gz', 'linux-x64.flatpak', 'macOS.zip')


def require(condition, reason):
    if not condition:
        raise ValueError(reason)


def api(path, body=None):
    command = ['gh', 'api', '-H', 'X-GitHub-Api-Version: 2026-03-10', REPO + path]
    if body is not None:
        command += ['--input', '-']
    return json.loads(subprocess.check_output(command, input=json.dumps(body).encode() if body else None))


def names(version):
    return {f'DartCAD-{version}-{end}' for end in FILES}


def site(version, online):
    expected = names(version)
    links = re.findall(r'https://github.com/ben-milanko/dart-cad/releases/download/([^"]+)',
                       Path('site/index.html').read_text())
    require(links and all(link in {f'v{version}/{name}' for name in expected} for link in links),
            'Update website download links before deploying')
    if online:
        release = api('/releases/tags/v' + version)
        require(not release['draft'] and not release['prerelease'] and
                {a['name'] for a in release['assets'] if a['state'] == 'uploaded' and a['size'] > 0}
                == expected | {'SHA256SUMS.txt'}, 'Missing public release downloads')


def github(version):
    dist = Path('dist')
    expected = names(version)
    require({f.name for f in dist.iterdir()} == expected and
            all(f.is_file() and not f.is_symlink() and f.stat().st_size for f in dist.iterdir()),
            'Expected exactly five nonempty downloads')
    with (dist / 'SHA256SUMS.txt').open('xb') as output:
        subprocess.run(['sha256sum', *sorted(expected)], cwd=dist, stdout=output, check=True)
    tag = 'v' + version
    require(not tag_sha(tag), 'Existing tag. Never replace a release.')
    subprocess.run(['gh', 'release', 'create', tag, '--target', os.environ['GITHUB_SHA'],
                    '--title', 'DartCAD ' + version, '--notes-file', f'app/release-notes/{version}-github.md',
                    *sorted(dist.iterdir())], check=True)


def tag_sha(tag):
    matches = api('/git/matching-refs/tags/' + tag)
    return next((r['object']['sha'] for r in matches if r['ref'] == 'refs/tags/' + tag), None)


def packages():
    order = re.search(r'^packages=\(([a-z_ ]+)\)$', Path('tool/release/packages.sh').read_text(), re.M)[1]
    for package in order.split():
        directory = Path('packages') / package
        spec = (directory / 'pubspec.yaml').read_text()
        version, = re.findall(r'^version: (\d+\.\d+\.\d+)$', spec, re.M)
        require(f'name: {package}' in spec.splitlines() and
                (directory / 'LICENSE').read_bytes() == Path('LICENSE').read_bytes(), 'Package mismatch')
        yield package, version, f'{package}-v{version}'


def published(package, version):
    try:
        with urlopen(f'https://pub.dev/api/packages/{package}/versions/{version}', timeout=30) as response:
            require(json.load(response)['version'] == version, 'Unexpected pub.dev response')
            return True
    except HTTPError as error:
        error.close()
        if error.code == 404:
            return False
        raise


def dispatch(package, version, tag):
    body = {'ref': tag, 'inputs': {'version': os.environ['REQUEST'], 'parent': os.environ['GITHUB_RUN_ID']}}
    run = api('/actions/workflows/publish-pub.yml/dispatches', body)['workflow_run_id']
    print(f'{tag} publishing in run {run}', flush=True)
    for _ in range(120):
        time.sleep(10)
        result = api(f'/actions/runs/{run}')
        if result['status'] == 'completed':
            require(result['conclusion'] == 'success', 'Package workflow failed')
            break
    else:
        raise TimeoutError('Package workflow timeout')
    for _ in range(60):
        if published(package, version):
            return
        time.sleep(5)
    raise TimeoutError('Version not yet visible on pub.dev')


def batch(step):
    for package, version, tag in packages():
        if published(package, version):
            print('Already published', tag)
            continue
        if step == 'probe':
            continue
        sha = os.environ['GITHUB_SHA']
        existing = tag_sha(tag)
        if step == 'tags' and not existing:
            existing = api('/git/refs', {'ref': 'refs/tags/' + tag, 'sha': sha})['object']['sha']
        require(existing == sha, 'Missing package tag or tag on another commit')
        if step == 'dispatch':
            dispatch(package, version, tag)


def worker():
    env = os.environ
    require(env['GITHUB_ACTOR'] == 'github-actions[bot]' and env['GITHUB_EVENT_NAME'] == 'workflow_dispatch'
            and env['GITHUB_REF_TYPE'] == 'tag' and env['PARENT'].isdigit(), 'Expected a release dispatch')
    parent = api('/actions/runs/' + env['PARENT'])
    require(parent['path'] == '.github/workflows/storeflight.yml' and parent['head_branch'] == 'main'
            and parent['event'] == 'workflow_dispatch' and parent['status'] == 'in_progress'
            and parent['display_title'].startswith('DartCAD release ' + env['REQUEST'] + ' ')
            and parent['head_sha'] == env['GITHUB_SHA'] == api('/git/ref/heads/main')['object']['sha'],
            'Expected the active main release at this commit')
    guard(dict(env, GITHUB_REF="refs/heads/" + parent["head_branch"], TARGETS="pub", MODE="release"),
          Path("app/pubspec.yaml").read_text())
    for package, version, tag in packages():
        if tag == env['GITHUB_REF_NAME']:
            if not published(package, version):
                with open(env['GITHUB_OUTPUT'], 'a') as output:
                    print('package=' + package, file=output)
            return
    raise ValueError('No package matches the tag')


if __name__ == '__main__':
    action = sys.argv[1]
    if action == 'worker':
        worker()
    elif action in ('tags', 'dispatch', 'probe'):
        batch(action)
    elif action == 'github':
        github(os.environ['VERSION'])
    elif action == 'site':
        site(os.environ['VERSION'], os.environ['MODE'] == 'release')
    else:
        sys.exit(2)
