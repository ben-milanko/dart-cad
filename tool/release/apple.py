"""Prepare only Runner for distribution. Never provision SwiftPM bundles."""
import base64
import datetime
import os
from pathlib import Path
import plistlib
import re
import subprocess
import sys

BUNDLE = 'dev.milanko.dartcad'
TEAM = re.search(r'^DEVELOPMENT_TEAM = (\w+)$',
                 Path('app/macos/Runner/Configs/AppInfo.xcconfig').read_text(), re.M)[1]


def validate(profile, platform):
    rights = profile['Entitlements']
    key = 'application-identifier' if platform == 'ios' else 'com.apple.application-identifier'
    if (profile['TeamIdentifier'] != [TEAM] or rights.get(key) != f'{TEAM}.{BUNDLE}'
            or profile.get('ProvisionedDevices') or profile.get('ProvisionsAllDevices')
            or rights.get('get-task-allow') or rights.get('com.apple.security.get-task-allow')
            or profile['ExpirationDate'] <= datetime.datetime.now(datetime.timezone.utc).replace(tzinfo=None)
            or not re.fullmatch('[0-9a-fA-F-]{36}', profile['UUID'])):
        raise ValueError('Expected a current DartCAD App Store profile for this platform')
    return profile['UUID']


def configure(platform):
    raw = base64.b64decode(os.environ['PROFILE'], validate=True)
    data = subprocess.run(['security', 'cms', '-D'], input=raw, capture_output=True, check=True)
    uuid = validate(plistlib.loads(data.stdout), platform)
    suffix = 'mobileprovision' if platform == 'ios' else 'provisionprofile'
    for directory in ('MobileDevice', 'Developer/Xcode/UserData'):
        path = Path.home() / 'Library' / directory / 'Provisioning Profiles'
        path.mkdir(parents=True, exist_ok=True)
        (path / f'{uuid}.{suffix}').write_bytes(raw)
    options = dict(method='app-store-connect', destination='export', teamID=TEAM,
                   signingStyle='manual', signingCertificate='Apple Distribution',
                   provisioningProfiles={BUNDLE: uuid}, manageAppVersionAndBuildNumber=False)
    if platform == 'macos':
        options['installerSigningCertificate'] = '3rd Party Mac Developer Installer'
    (Path(os.environ['RUNNER_TEMP']) / 'export.plist').write_bytes(plistlib.dumps(options))


def signing(project, platform, uuid):
    # Release configuration of the application target only. A global identity
    # signs SwiftPM privacy resources too (ITMS-90284).
    target = {'ios': '97C147071CF9000F007C117D', 'macos': '33CC10FD2044A3C60003C045'}[platform]
    start = project.index(target + ' /* Release */ = {')
    begin = project.index('buildSettings = {', start) + len('buildSettings = {')
    end = project.index('\n\t\t\t};', begin)
    body = re.sub(r'\n\s*(CODE_SIGN_STYLE|CODE_SIGN_IDENTITY|PROVISIONING_PROFILE_SPECIFIER) = .*?;',
                  '', project[begin:end])
    return (project[:begin] + '\n\t\t\t\tCODE_SIGN_STYLE = Manual;'
            '\n\t\t\t\tCODE_SIGN_IDENTITY = "Apple Distribution";'
            f'\n\t\t\t\tPROVISIONING_PROFILE_SPECIFIER = "{uuid}";' + body + project[end:])


def archive(platform, signed):
    temp = Path(os.environ['RUNNER_TEMP'])
    project = Path(f'app/{platform}/Runner.xcodeproj/project.pbxproj')
    original = project.read_text()
    args = ['xcodebuild', 'archive', '-workspace', f'{platform}/Runner.xcworkspace',
            '-scheme', 'Runner', '-configuration', 'Release', '-destination',
            'generic/platform=iOS' if platform == 'ios' else 'generic/platform=macOS',
            '-archivePath', str(temp / 'Runner.xcarchive')]
    if platform == 'macos':
        args += ['DARTCAD_BUILD=install', 'DARTCAD_STORE_ARCHIVE=YES', 'ONLY_ACTIVE_ARCH=NO']
    try:
        if signed:
            uuid = plistlib.loads((temp / 'export.plist').read_bytes())['provisioningProfiles'][BUNDLE]
            project.write_text(signing(original, platform, uuid))
        else:
            args += ['CODE_SIGNING_ALLOWED=NO', 'CODE_SIGNING_REQUIRED=NO']
        subprocess.run(args, cwd='app', check=True)
    finally:
        if signed:
            project.write_text(original)
    path, = (temp / 'Runner.xcarchive/Products/Applications').glob('*.app')
    info = path / 'Info.plist'
    if platform == 'macos':
        if path.name != 'DartCAD.app':
            raise ValueError('Wrong Mac product')
        info = path / 'Contents/Info.plist'
        subprocess.run(['lipo', path / 'Contents/MacOS/DartCAD', '-verify_arch', 'arm64', 'x86_64'],
                       check=True)
    data = plistlib.loads(info.read_bytes())
    if (data['CFBundleIdentifier'] != BUNDLE or
            data['CFBundleShortVersionString'] + '+' + data['CFBundleVersion'] != os.environ['REQUEST']):
        raise ValueError('Unexpected archived identifier or version')


if __name__ == '__main__':
    if sys.argv[1] == 'configure':
        os.umask(0o077)
        configure(sys.argv[2])
    else:
        archive(sys.argv[2], sys.argv[1] == 'store')
