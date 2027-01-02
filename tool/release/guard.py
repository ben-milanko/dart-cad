"""Resolve the manual request before scheduling any privileged job."""
import os
from pathlib import Path
import re

TARGETS = ('ios', 'macos', 'play', 'microsoft', 'snap', 'github', 'pub', 'app', 'site')


def guard(env, manifest):
    if (env['GITHUB_EVENT_NAME'] != 'workflow_dispatch' or
            env['GITHUB_REPOSITORY'] != 'ben-milanko/dart-cad' or
            env['GITHUB_REF'] != 'refs/heads/main'):
        raise ValueError('Release from main only')
    version, = re.findall(r'^version: ([0-9]+\.[0-9]+\.[0-9]+\+[0-9]+)$', manifest, re.M)
    if env['REQUEST'] != version:
        raise ValueError('Enter the full app version including +build')
    if env['MODE'] not in ('rehearsal', 'build', 'release'):
        raise ValueError('Unknown mode')
    targets = TARGETS if env['TARGETS'] == 'all' else env['TARGETS'].split(',')
    if not set(targets) <= set(TARGETS) or len(set(targets)) != len(targets):
        raise ValueError('Expected all or unique comma-separated targets')
    return {'version': version.split('+')[0], **{t: str(t in targets).lower() for t in TARGETS}}


if __name__ == '__main__':
    outputs = guard(os.environ, Path('app/pubspec.yaml').read_text())
    with open(os.environ['GITHUB_OUTPUT'], 'a') as file:
        for key, value in outputs.items():
            print(f'{key}={value}', file=file)
