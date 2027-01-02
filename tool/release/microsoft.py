"""Commit only the MSIX and release notes verified against the live submission."""
import base64
import io
import json
import os
from pathlib import Path
import re
import time
import urllib.parse
import urllib.request
import uuid
import zipfile
from copy import deepcopy
from xml.etree import ElementTree

PRODUCT = '9P7H4ZJNW8ZP'
BASE = 'https://manage.devcenter.microsoft.com/v1.0/my/applications/' + PRODUCT
PACKAGE = Path('app/build/store/DartCAD.msix')


class Refused(Exception):
    """Fixed messages only. Never log a response, URL or token."""


def require(ok, message):
    if not ok:
        raise Refused(message)


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *args):
        raise Refused('Unexpected redirect')


def request(url, method='GET', data=None, headers=None, blob=False):
    limit = 512 * 1024**2 if blob else 8 * 1024**2
    req = urllib.request.Request(url, data, headers or {}, method=method)
    with urllib.request.build_opener(NoRedirect).open(req, timeout=90) as response:
        raw = response.read(limit + 1)
        require(len(raw) <= limit, 'Unexpected response size')
        return raw if blob else json.loads(raw or b'{}')


def canonical(value):
    return json.dumps(value, sort_keys=True, separators=(',', ':'), ensure_ascii=False).encode()


def token_for_store():
    from cryptography.hazmat.primitives import hashes
    from cryptography.hazmat.primitives.asymmetric import padding
    from cryptography.hazmat.primitives.serialization.pkcs12 import load_key_and_certificates
    env = os.environ
    tenant, client = env['MSSTORE_TENANT_ID'], env['MSSTORE_CLIENT_ID']
    if not re.fullmatch(r'[0-9a-fA-F-]{36}', tenant):
        raise ValueError('Invalid tenant')
    key, cert, _ = load_key_and_certificates(base64.b64decode(env['MSSTORE_CERTIFICATE_BASE64'], validate=True), env['MSSTORE_CERTIFICATE_PASSWORD'].encode())
    url = 'https://login.microsoftonline.com/' + tenant + '/oauth2/token'
    def b64(raw): return base64.urlsafe_b64encode(raw).rstrip(b'=')
    header = {'alg': 'RS256', 'typ': 'JWT', 'x5t': b64(cert.fingerprint(hashes.SHA1())).decode()}
    now = int(time.time())
    claims = {'aud': url, 'iss': client, 'sub': client, 'jti': str(uuid.uuid4()), 'nbf': now - 30, 'exp': now + 300}
    unsigned = b64(canonical(header)) + b'.' + b64(canonical(claims))
    assertion = unsigned + b'.' + b64(key.sign(unsigned, padding.PKCS1v15(), hashes.SHA256()))
    body = urllib.parse.urlencode({'grant_type': 'client_credentials', 'client_id': client, 'resource': 'https://manage.devcenter.microsoft.com', 'client_assertion_type': 'urn:ietf:params:oauth:client-assertion-type:jwt-bearer', 'client_assertion': assertion.decode()}).encode()
    return request(url, 'POST', body, {'Content-Type': 'application/x-www-form-urlencoded'})['access_token']


# microsoft/msstore-cli v0.4.5, MSStore.API/Packaged/Models/DevCenterSubmission.
# System.Text.Json writes PascalCase properties including nulls. Dictionary
# keys and untyped platform overrides are data and retain their original case.
def model(source, fields, **children):
    if source is None:
        return None
    result = {}
    for name in fields.split():
        key = name[0].lower() + name[1:]
        value = source.get(key, DEFAULTS.get(name))
        result[name] = children[name](value) if value is not None and name in children else value
    return result


DEFAULTS = dict.fromkeys("""
    AutomaticBackupEnabled CanInstallOnRemovableMedia IsGameDvrEnabled HasExternalInAppProducts
    MeetAccessibilityGuidelines AllowMicrosoftDecideAppAvailabilityToFutureDeviceFamilies
    IsAdvancedPricingModel IsMandatoryUpdate IsPackageRollout IsLocalMultiplayer IsLocalCooperative
    IsOnlineMultiplayer IsOnlineCooperative IsBroadcastingPrivilegeGranted IsCrossPlayEnabled
""".split(), False)
DEFAULTS['PackageRolloutPercentage'] = 0


def rows(fields, **children):
    return lambda items: [model(item, fields, **children) for item in items]


def mapping(fields, **children):
    return lambda items: {key: model(item, fields, **children) for key, item in items.items()}


def store_date(value):
    # System.Text.Json trims trailing fractional zeros on ISO DateTime values.
    return re.sub(r'(\.\d*?)0+(?=Z?$)', r'\1', value).replace('.Z', 'Z').rstrip('.')


def validate_write(submission):
    price = (submission.get('pricing') or {}).get('priceId')
    require(isinstance(price, str) and price.strip() and price.strip().lower() != 'base',
            'Cannot preserve the draft price.')
    for listing in submission['listings'].values():
        for image in listing['baseListing'].get('images') or []:
            require(not image.get('description'), 'Cannot preserve a non-empty image description.')


def writable(submission):
    body = model(submission, """
        Id ApplicationCategory Pricing Visibility TargetPublishMode TargetPublishDate Listings
        HardwarePreferences AutomaticBackupEnabled CanInstallOnRemovableMedia IsGameDvrEnabled
        GamingOptions HasExternalInAppProducts MeetAccessibilityGuidelines NotesForCertification
        Status StatusDetails FileUploadUrl ApplicationPackages PackageDeliveryOptions EnterpriseLicensing
        AllowMicrosoftDecideAppAvailabilityToFutureDeviceFamilies AllowTargetFutureDeviceFamilies
        FriendlyName Trailers
    """, Pricing=lambda p: model(p, 'TrialPeriod MarketSpecificPricings PriceId IsAdvancedPricingModel'),
        TargetPublishDate=store_date,
        Listings=mapping('BaseListing PlatformOverrides', BaseListing=lambda base: model(base, """
            Keywords Description Features ReleaseNotes Images RecommendedHardware MinimumHardware
            Title LicenseTerms CopyrightAndTrademarkInfo ShortDescription ShortTitle VoiceTitle DevStudio
        """, Images=rows('FileName FileStatus Id ImageType'))),
        ApplicationPackages=rows("""
            FileName FileStatus Id Version Architecture Languages Capabilities MinimumDirectXVersion
            MinimumSystemRam
        """),
        PackageDeliveryOptions=lambda d: model(d, 'PackageRollout IsMandatoryUpdate MandatoryUpdateEffectiveDate',
            MandatoryUpdateEffectiveDate=store_date,
            PackageRollout=lambda r: model(r, 'IsPackageRollout PackageRolloutPercentage '
                                             'PackageRolloutStatus FallbackSubmissionId')),
        StatusDetails=lambda d: model(d, 'Errors Warnings CertificationReports',
            Errors=rows('Code Details'), Warnings=rows('Code Details'),
            CertificationReports=rows('Date ReportUrl')),
        GamingOptions=rows("""
            Genres IsLocalMultiplayer IsLocalCooperative IsOnlineMultiplayer IsOnlineCooperative
            IsBroadcastingPrivilegeGranted IsCrossPlayEnabled KinectDataForExternal
        """),
        Trailers=rows('Id VideoFileName VideoFileId TrailerAssets',
            TrailerAssets=mapping('Title ImageList', ImageList=rows('FileName Id Description'))))
    families = dict(body['AllowTargetFutureDeviceFamilies'] or {})
    for family in ('Desktop', 'Mobile', 'Holographic', 'Xbox'):
        families.setdefault(family, family == 'Desktop')
    body['AllowTargetFutureDeviceFamilies'] = families
    return body


def settings(document):
    result = deepcopy(document)
    # Remove only transaction metadata, the package and the one field we write.
    for key in ('id', 'submissionId', 'status', 'statusDetails', 'fileUploadUrl',
                'lastModifiedDate', 'applicationPackages'):
        result.pop(key, None)
    result['listings']['en-us']['baseListing'].pop('releaseNotes', None)
    validate_write(result)
    require(result.get('visibility') and result.get('targetPublishMode')
            and isinstance(result.get('allowTargetFutureDeviceFamilies'), dict)
            and isinstance(result.get('allowMicrosoftDecideAppAvailabilityToFutureDeviceFamilies'), bool),
            'Cannot establish availability')
    return canonical(result)


def verify_package(path, version):
    source = ElementTree.parse('app/packaging/windows/AppxManifest.xml').find('{*}Identity')
    with zipfile.ZipFile(path) as package:
        identity = ElementTree.fromstring(package.read('AppxManifest.xml')).find('{*}Identity')
        require(identity.attrib == dict(source.attrib, Version=version + '.0')
                and 'AppxSignature.p7x' not in package.namelist(), 'Wrong package identity or version')


def verify_blob(url, path):
    require(re.fullmatch(r'https://[a-z0-9]{3,24}\.blob\.core\.windows\.net/[^?#\s]+\?[^#\s]+', url),
            'Unexpected upload host')
    raw = request(url.replace('+', '%2B'), blob=True)
    with zipfile.ZipFile(io.BytesIO(raw)) as archive:
        require(archive.namelist() == [path.name]
                and archive.getinfo(path.name).file_size == path.stat().st_size
                and archive.read(path.name) == path.read_bytes(), 'Unexpected staged files')


def store():
    headers = {'Authorization': 'Bearer ' + token_for_store(), 'Content-Type': 'application/json; charset=utf-8'}

    def call(path='', method='GET', body=None):
        return request(BASE + path, method, canonical(body) if body else None, headers)
    return call


def current(call):
    app = call()
    require(isinstance(app, dict) and app.get('id') == PRODUCT, 'Unexpected product')

    def reference(item):
        require(isinstance(item, dict), 'Missing submission reference')
        sid = item.get('id')
        require(isinstance(sid, str) and re.fullmatch('[0-9]+', sid), 'Invalid submission reference')
        return sid

    live = reference(app.get('lastPublishedApplicationSubmission'))
    # Partner Center can omit this member when there is no draft.
    pending = app.get('pendingApplicationSubmission')
    return live, None if pending is None else reference(pending)


def submission(sid):
    require(re.fullmatch('[0-9]+', sid), 'Invalid submission reference')
    return '/submissions/' + sid


def publish(call, stage, version, notes, path=PACKAGE):
    live, pending = current(call)
    require(pending is None, 'Existing submission. Wait for it to clear.')
    published = call(submission(live))
    require(published['id'] == live, 'Unexpected published submission')
    baseline = settings(published)
    if stage is None:  # rehearsal
        return
    require(0 < len(notes) <= 500, 'Invalid notes')
    verify_package(path, version)
    stage()
    latest, sid = current(call)
    require(latest == live and sid and sid != live, 'Missing or unrelated draft')
    url = submission(sid)

    def read():
        draft = call(url)
        require(isinstance(draft, dict) and draft.get('id') == sid and draft.get('status') == 'PendingCommit',
                'Draft is no longer editable')
        require(settings(draft) == baseline, 'Store settings changed. Leaving draft uncommitted.')
        packages = draft.get('applicationPackages')
        require(isinstance(packages, list) and all(isinstance(p, dict) for p in packages),
                'Missing draft packages')
        rows = [p for p in packages if p.get('fileStatus') != 'PendingDelete']
        require(len(rows) == 1 and rows[0].get('fileName') == path.name
                and rows[0].get('fileStatus') == 'PendingUpload'
                and rows[0].get('version') in (None, '', version + '.0'), 'Unexpected package')
        require(isinstance(draft.get('fileUploadUrl'), str) and draft['fileUploadUrl'], 'Missing upload URL')
        verify_blob(draft['fileUploadUrl'], path)
        return draft

    draft = read()
    draft['listings']['en-us']['baseListing']['releaseNotes'] = notes
    call(url, 'PUT', writable(draft))
    saved = read()
    saved_notes = saved['listings']['en-us']['baseListing'].get('releaseNotes')
    require(isinstance(saved_notes, str) and saved_notes.replace('\r\n', '\n').strip() == notes
            and canonical(saved['applicationPackages']) == canonical(draft['applicationPackages'])
            and current(call) == (live, sid) and settings(call(submission(live))) == baseline,
            'Notes, package or publication changed during save')
    try:
        call(url + '/commit', 'POST')
    except Exception:
        print('No commit receipt. Checking status without retrying the write.')
    for _ in range(21):
        response = call(url + '/status')
        require(isinstance(response, dict), 'Unexpected status response')
        status = response.get('status')
        details = response.get('statusDetails')
        if details is not None:
            require(isinstance(details, dict) and details.get('errors') in (None, []),
                    'Unexpected submission errors')
        if status in ('PreProcessing', 'Certification', 'Release', 'PendingPublication',
                      'Publishing', 'Published'):
            return
        require(status == 'CommitStarted', 'Submission not confirmed')
        time.sleep(15)
    raise Refused('Commit still pending. Check Partner Center.')
