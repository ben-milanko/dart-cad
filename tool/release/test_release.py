import datetime
import os
import re
from pathlib import Path
from types import SimpleNamespace
import unittest
from unittest.mock import patch
from urllib.error import HTTPError

import yaml

import apple
import delivery
import generate
import guard
import setup_github as setup
import snap_review


class Policy(unittest.TestCase):
    def setUp(self):
        self.version = '1.2.3+10'
        self.spec = 'version: ' + self.version
        self.request = dict(GITHUB_EVENT_NAME='workflow_dispatch', GITHUB_REPOSITORY=setup.REPO,
                            GITHUB_REF='refs/heads/main', REQUEST=self.version, TARGETS='all', MODE='rehearsal')

    def test_guard(self):
        self.assertEqual(guard.guard(self.request, self.spec)['version'], '1.2.3')
        for target in guard.TARGETS:
            result = guard.guard(dict(self.request, TARGETS=target), self.spec)
            self.assertEqual([t for t in guard.TARGETS if result[t] == 'true'], [target])
        for changes in [dict(GITHUB_REF='refs/tags/main'), dict(GITHUB_EVENT_NAME='push'),
                        dict(GITHUB_REPOSITORY='fork/app'), dict(GITHUB_REF='refs/heads/feature'),
                        dict(REQUEST='1.2.3'), dict(REQUEST='1.2.3+9'), dict(REQUEST='1.2.3+10\n'),
                        dict(MODE='Release'), dict(TARGETS=''), dict(TARGETS='all,play'), dict(TARGETS='ios,ios')]:
            with self.subTest(changes=changes), self.assertRaises(ValueError):
                guard.guard(dict(self.request, **changes), self.spec)

    def test_workflow(self):
        folder = Path('.github/workflows')
        raw = (folder / 'storeflight.yml').read_text()
        self.assertEqual(raw.split(generate.MARK)[1], generate.generate(Path('storeflight.yaml').read_bytes()))
        workflow = yaml.safe_load(raw)
        self.assertEqual(set(workflow[True]), {'workflow_dispatch'})
        self.assertEqual(workflow[True]['workflow_dispatch']['inputs']['mode']['default'], 'rehearsal')
        self.assertEqual(set(guard.TARGETS) | {'version'}, workflow['jobs']['guard']['outputs'].keys())
        self.assertEqual(set(setup.SECRETS), set(re.findall(r'secrets\.(\w+)', raw)))
        for path in ['storeflight', 'publish-pub', 'windows', 'release-checks']:
            doc = yaml.safe_load((folder / (path + '.yml')).read_text())
            self.assertNotIn('push', doc[True])
            for name, job in doc['jobs'].items():
                self.assertNotIn('self-hosted', str(job))
                if job.get('permissions', doc['permissions']).get('contents') == 'write':
                    self.assertEqual((path, name), ('storeflight', 'publish'))
                if 'secrets.' in str(job):
                    self.assertEqual(job['environment'], setup.ENV)
                    self.assertIn('guard', job['needs'])
                for step in job.get('steps', []):
                    if 'uses' in step:
                        self.assertRegex(step['uses'], r'@[0-9a-f]{40}$')
                        if 'checkout@' in step['uses']:
                            self.assertIs(step['with']['persist-credentials'], False)
        for name in generate.LANES:
            job = workflow['jobs'][name]
            self.assertNotIn('upload-artifact', str(job))
            self.assertEqual(job['steps'][-1]['if'], generate.ACCESS)

    def test_optional_job_dependencies(self):
        jobs = yaml.safe_load(Path('.github/workflows/storeflight.yml').read_text())['jobs']
        for name, job in jobs.items():
            needs = job.get('needs', [])
            if isinstance(needs, str):
                needs = [needs]
            # Even a successful parent can have a skipped ancestor. Require
            # explicit gating at every edge, including the conditional guard.
            if needs:
                with self.subTest(job=name):
                    condition = job.get('if', '')
                    self.assertIn('!cancelled()', condition)
                    for parent in needs:
                        comparison = '!=' if name == 'incomplete' else '=='
                        self.assertIn(f"needs.{parent}.result {comparison} 'success'", condition)
        self.assertIn("needs.guard.outputs.pub == 'true'", jobs['packages']['if'])
        self.assertNotIn('outputs.github', jobs['packages']['if'])
        self.assertEqual(set(jobs['incomplete']['needs']), set(jobs) - {'incomplete'})

    def test_stores(self):
        config = yaml.safe_load(Path('storeflight.yaml').read_text())
        self.assertEqual(config['schema'], 2)
        self.assertRegex(config['ci']['cli']['ref'], '^[0-9a-f]{40}$')
        stores = config['profiles']['production']['destinations']
        self.assertEqual(stores['google_play']['on_existing_review'], 'error')
        self.assertEqual(stores['google_play']['track'], 'production')
        self.assertEqual(stores['microsoft_store']['package_version'], '{version}.0')
        self.assertFalse(stores['microsoft_store']['submit_for_review'])
        self.assertEqual(stores['snap']['channels'], ['latest/stable'])
        for platform in ['ios', 'macos']:
            self.assertEqual(stores['apple']['bundle_id_' + platform], apple.BUNDLE)
            original = Path(f'app/{platform}/Runner.xcodeproj/project.pbxproj').read_text()
            signed = apple.signing(original, platform, 'PROFILE')
            self.assertEqual(signed.count('Apple Distribution'), 1)
            self.assertEqual(signed.count('"PROFILE"'), 1)

    def test_profile(self):
        now = datetime.datetime.now(datetime.timezone.utc).replace(tzinfo=None)
        p = dict(TeamIdentifier=[apple.TEAM], UUID='1' * 36, ExpirationDate=now+datetime.timedelta(days=1),
                 Entitlements={'application-identifier': apple.TEAM + '.' + apple.BUNDLE})
        self.assertEqual(apple.validate(p, 'ios'), p['UUID'])
        for change in [dict(TeamIdentifier=['other']), dict(ExpirationDate=now), dict(Entitlements={}),
                       dict(ProvisionedDevices=['device']), dict(ProvisionsAllDevices=True)]:
            with self.assertRaises(ValueError):
                apple.validate(dict(p, **change), 'ios')

    def test_snap(self):
        for state in ['ManualReviewPending', 'NeedsInformation', 'ReviewQueued', 'ReviewInProgress', 'unknown']:
            with self.assertRaises(ValueError):
                snap_review.check([SimpleNamespace(version='1', status=state)], '2')

    def test_package_order(self):
        packages = list(delivery.packages())
        names = [name for name, _, _ in packages]
        self.assertEqual({'packages/' + name for name in names},
                         set(yaml.safe_load(Path('pubspec.yaml').read_text())['workspace']) - {'app'})
        for i, (name, version, tag) in enumerate(packages):
            deps = yaml.safe_load(Path(f'packages/{name}/pubspec.yaml').read_text()).get('dependencies', {})
            self.assertFalse(set(deps) & set(names[i:]))
            self.assertEqual(tag, f'{name}-v{version}')

    def test_registry_failure_and_skip(self):
        with patch.object(delivery, 'urlopen', side_effect=HTTPError('', 429, '', {}, None)):
            with self.assertRaises(HTTPError):
                delivery.batch('tags')
        with patch.object(delivery, 'published', return_value=True), patch.object(delivery, 'api') as api, patch('builtins.print'):
            delivery.batch('dispatch')
            api.assert_not_called()
        with patch.object(delivery, 'published', return_value=False), patch.dict(os.environ, GITHUB_SHA='new'), \
                patch.object(delivery, 'tag_sha', return_value='old'), self.assertRaises(ValueError):
            delivery.batch('tags')

    def test_check_only(self):
        policy = dict(deployment_branch_policy=dict(protected_branches=False, custom_branch_policies=True))
        main = dict(name='main', type='branch')
        self.assertTrue(setup.limited(policy, [main]))
        for rules in [[], [dict(main, type='tag')], [main, dict(main, name='*')]]:
            self.assertFalse(setup.limited(policy, rules))
        with patch.object(setup, 'inspect', return_value=(policy, [main])), \
                patch.object(setup, 'gh', return_value=b'') as gh, patch.object(setup, 'ask_location', return_value=None), \
                patch.object(setup, 'api') as api, patch.object(setup, 'upload') as upload, patch('builtins.print'):
            self.assertEqual(setup.setup(True), 1)
            self.assertEqual(gh.call_args.args[:2], ('secret', 'list'))
            api.assert_not_called()
            upload.assert_not_called()

    def test_dispatch_requires_active_matching_parent(self):
        event = dict(GITHUB_ACTOR='github-actions[bot]', GITHUB_EVENT_NAME='workflow_dispatch',
                     GITHUB_REF_TYPE='tag', GITHUB_REF_NAME='cad_model-v1.2.3', PARENT='42',
                     GITHUB_SHA='abc', GITHUB_REPOSITORY=setup.REPO, REQUEST=self.version)
        parent = dict(path='.github/workflows/storeflight.yml', head_branch='main', status='in_progress',
                      event='workflow_dispatch', display_title='DartCAD release 1.2.3+10 (pub)', head_sha='abc')
        def api(path):
            return parent if path == '/actions/runs/42' else {'object': {'sha': 'abc'}}
        with patch.dict(os.environ, event), patch.object(delivery, 'api', side_effect=api), \
                patch.object(delivery, 'packages', return_value=[('cad_model', '1.2.3', event['GITHUB_REF_NAME'])]), \
                patch.object(delivery, 'published', return_value=True) as published, \
                patch.object(Path, 'read_text', return_value=self.spec):
            delivery.worker()
            published.assert_called_once_with('cad_model', '1.2.3')
            for change in [dict(head_branch='other'), dict(status='completed'), dict(head_sha='other'),
                           dict(display_title='DartCAD build 1.2.3+10 (all)')]:
                with patch.dict(parent, change), self.assertRaises(ValueError):
                    delivery.worker()

    def test_dispatch_waits_for_visibility(self):
        with patch.dict(os.environ, REQUEST=self.version, GITHUB_RUN_ID='42'), \
                patch.object(delivery, 'api', side_effect=[dict(workflow_run_id=11), dict(status='in_progress'),
                             dict(status='completed', conclusion='success')]) as api, \
                patch.object(delivery.time, 'sleep'), patch.object(delivery, 'published', side_effect=[False, True]), \
                patch('builtins.print'):
            delivery.dispatch('cad_model', '1.2.3', 'cad_model-v1.2.3')
            self.assertEqual(api.call_args_list[0].args[1]['ref'], 'cad_model-v1.2.3')
            self.assertEqual(api.call_args_list[-1].args[0], '/actions/runs/11')

    def test_apple_reviews(self):
        import store
        links = {'self': 'https://example.invalid/reviews'}
        with patch.dict(os.environ, ASC_API_KEY_ID='test', ASC_API_KEY_P8='test', ASC_API_ISSUER_ID='test'), \
                patch.object(store, 'jwt'), patch.object(store.microsoft, 'request') as request:
            request.return_value = dict(data=[], links=links)
            store.check_apple('macos')
            for response in (dict(data=[{}], links=links), dict(data=[], links=dict(links, next='more')),
                             dict(links=links), dict(data=[]), dict(data=[], links={})):
                request.return_value = response
                with self.subTest(response=response), self.assertRaises(store.microsoft.Refused):
                    store.check_apple('macos')

    def test_play_without_releases(self):
        import store
        responses = [{'access_token': 'test'}, {'id': 'edit'}, {'track': 'production'}, {}]
        with patch.dict(os.environ, PLAY_STORE_SERVICE_ACCOUNT_JSON='{"client_email":"test","private_key":"test"}'), \
                patch.object(store, 'jwt', return_value='test'), \
                patch.object(store.microsoft, 'request', side_effect=responses) as request:
            store.check_play()
            self.assertEqual(request.call_args.args[1], 'DELETE')
            self.assertFalse(any(':commit' in call.args[0] for call in request.call_args_list))
            request.reset_mock()
            request.side_effect = [responses[0], {'id': ''}]
            with self.assertRaises(store.microsoft.Refused):
                store.check_play()
            self.assertEqual(request.call_count, 2)
            request.side_effect = [*responses[:2], {}, {}]
            with self.assertRaises(store.microsoft.Refused):
                store.check_play()
            self.assertEqual(request.call_args.args[1], 'DELETE')

    def test_store_error_location_only(self):
        import store
        try:
            raise KeyError('private-marker')
        except KeyError as error:
            message = store.failure(error)
        self.assertRegex(message, r'KeyError at test_release\.py:\d+')
        self.assertNotIn('private-marker', message)
