from copy import deepcopy
from unittest import TestCase
from unittest.mock import patch

import microsoft as ms


class Draft(TestCase):
    def setUp(self):
        self.live = dict(id='1', status='Published', visibility='Public', pricing=dict(priceId='Free'),
                         allowTargetFutureDeviceFamilies={'Desktop': True}, targetPublishMode='Immediate',
                         allowMicrosoftDecideAppAvailabilityToFutureDeviceFamilies=False,
                         listings={'en-us': {'baseListing': {'title': 'App', 'images': [{'fileName': 'app.png'}]}}},
                         applicationPackages=[dict(fileName='old.msix', fileStatus='Uploaded')])
        self.draft = dict(deepcopy(self.live), id='2', status='PendingCommit', fileUploadUrl='private',
                          applicationPackages=[dict(fileName='DartCAD.msix', fileStatus='PendingUpload')])
        self.pending = None
        self.status = dict(status='Certification', statusDetails={'errors': []})
        self.writes = []
        self.mutate = lambda: None

    def call(self, path='', method='GET', body=None):
        if method == 'PUT':
            self.writes.append('save')
            self.draft['listings']['en-us']['baseListing']['releaseNotes'] = body['Listings']['en-us']['BaseListing']['ReleaseNotes']
            self.mutate()
        elif path.endswith('/commit'):
            self.writes.append('commit')
            raise TimeoutError()
        elif path.endswith('/status'):
            return self.status
        elif not path:
            app = dict(id=ms.PRODUCT, lastPublishedApplicationSubmission=dict(id='1'))
            if self.pending is not None:
                app['pendingApplicationSubmission'] = self.pending
            return app
        else:
            return deepcopy({'/submissions/1': self.live, '/submissions/2': self.draft}[path])

    def stage(self):
        self.writes.append('stage')
        self.pending = dict(id='2')

    def publish(self):
        with patch.object(ms, 'verify_package'), patch.object(ms, 'verify_blob'):
            ms.publish(self.call, self.stage, '1.2.3', 'Notes')

    def test_one_commit_even_after_timeout(self):
        self.publish()
        self.assertEqual(self.writes, ['stage', 'save', 'commit'])

    def test_rehearsal_and_busy(self):
        self.assertNotIn('pendingApplicationSubmission', self.call())
        ms.publish(self.call, None, '1.2.3', 'Notes')
        self.pending = dict(id='2')
        with self.assertRaises(ms.Refused):
            self.publish()
        self.assertEqual(self.writes, [])

    def test_submission_references(self):
        app = self.call()
        self.assertEqual(ms.current(lambda: dict(app, pendingApplicationSubmission=None)), ('1', None))
        with self.assertRaises(ms.Refused):
            ms.current(lambda: dict(id=ms.PRODUCT))
        with self.assertRaises(ms.Refused):
            ms.current(lambda: dict(app, lastPublishedApplicationSubmission=None))
        for key in ('lastPublishedApplicationSubmission', 'pendingApplicationSubmission'):
            for bad in ({}, [], False, '', {'id': None}, {'id': 1}, {'id': 'x'}):
                with self.subTest(key=key, bad=bad), self.assertRaises(ms.Refused):
                    ms.current(lambda: {**app, key: bad})

    def test_missing_draft_or_saved_notes(self):
        with patch.object(self, 'stage'), self.assertRaises(ms.Refused):
            self.publish()
        self.mutate = lambda: self.draft['listings']['en-us']['baseListing'].pop('releaseNotes')
        with self.assertRaises(ms.Refused):
            self.publish()
        self.assertEqual(self.writes, ['stage', 'save'])

    def test_missing_staged_fields(self):
        for key in ('status', 'applicationPackages', 'fileUploadUrl', 'fileName', 'fileStatus'):
            with self.subTest(key=key):
                self.setUp()
                target = self.draft if key in self.draft else self.draft['applicationPackages'][0]
                del target[key]
                with self.assertRaises(ms.Refused):
                    self.publish()
                self.assertEqual(self.writes, ['stage'])

    def test_status_details(self):
        for status in ({'status': 'Certification'}, {'status': 'Published', 'statusDetails': {}}):
            self.status = status
            self.publish()
            self.setUp()
        for status in ({}, {'status': 'CommitFailed'}, {'status': 'Published', 'statusDetails': []},
                       {'status': 'Published', 'statusDetails': {'errors': {}}},
                       {'status': 'Published', 'statusDetails': {'errors': [{'code': 'error'}]}}):
            self.status = status
            with self.subTest(status=status), self.assertRaises(ms.Refused):
                self.publish()
            self.setUp()

    def test_drift_during_upload(self):
        self.draft['pricing']['priceId'] = 'Tier1'
        with self.assertRaises(ms.Refused):
            self.publish()
        self.assertEqual(self.writes, ['stage'])

    def test_drift_after_save(self):
        for change in [dict(pricing={'priceId': 'Tier1'}), dict(visibility='Hidden'),
                       dict(allowTargetFutureDeviceFamilies={'Xbox': True}), dict(unknown=True),
                       dict(targetPublishMode='Manual'), dict(sales=[1]), dict(status='Certification'),
                       dict(applicationPackages=[]), dict(listings={'en-us': {'baseListing': {'title': 'Other'}}})]:
            with self.subTest(change=change):
                self.setUp()
                self.mutate = lambda: self.draft.update(change)
                with self.assertRaises(ms.Refused):
                    self.publish()
                self.assertNotIn('commit', self.writes)

    def test_missing_price_or_blob(self):
        self.live['pricing']['priceId'] = 'Base'
        with self.assertRaises(ms.Refused):
            self.publish()
        with self.assertRaises(ms.Refused):
            ms.verify_blob('https://example.invalid', ms.PACKAGE)
