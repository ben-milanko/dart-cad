from copy import deepcopy
from unittest import TestCase
from unittest.mock import patch

import microsoft as ms


class Draft(TestCase):
    def setUp(self):
        self.live = dict(id='1', status='Published', visibility='Public', pricing=dict(priceId='Free'),
                         allowTargetFutureDeviceFamilies={'Desktop': True}, targetPublishMode='Immediate',
                         allowMicrosoftDecideAppAvailabilityToFutureDeviceFamilies=False,
                         listings={'en-us': {'baseListing': {'releaseNotes': 'Old', 'title': 'App'}}},
                         applicationPackages=[dict(fileName='old.msix', fileStatus='Uploaded')])
        self.draft = dict(deepcopy(self.live), id='2', status='PendingCommit', fileUploadUrl='private',
                          applicationPackages=[dict(fileName='DartCAD.msix', fileStatus='PendingUpload')])
        self.pending = None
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
            return dict(status='Certification')
        elif not path:
            return dict(id=ms.PRODUCT, lastPublishedApplicationSubmission=dict(id='1'),
                        pendingApplicationSubmission=self.pending)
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
        ms.publish(self.call, None, '1.2.3', 'Notes')
        self.pending = dict(id='2')
        with self.assertRaises(ms.Refused):
            self.publish()
        self.assertEqual(self.writes, [])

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
