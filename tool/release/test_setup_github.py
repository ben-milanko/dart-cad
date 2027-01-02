"""Synthetic locations and mocked subprocesses only. No GitHub or Keychain access."""
from contextlib import ExitStack, redirect_stderr, redirect_stdout
import io
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
from types import SimpleNamespace
import unittest
from unittest.mock import patch

import setup_github as setup


class SetupTests(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        self.locations = self.root / 'locations.json'
        self.fixture = self.root / 'synthetic-input'
        self.fixture.write_bytes(b'file-sentinel')
        self.locations.write_text(json.dumps({
            'ASC_API_KEY_P8': str(self.fixture),
            'ASC_API_KEY_ID': 'keychain:synthetic-service',
        }))
        self.output = io.StringIO()
        self.remote = []
        self.sent = {}
        self.policy = (dict(deployment_branch_policy=dict(protected_branches=False, custom_branch_policies=True)),
                       [dict(type='branch', name='main')])
        # Some sandboxes mount an empty .git at the temporary root.
        # Isolate the fixture from markers above its own directory.
        lexists = os.path.lexists
        ancestors = {p / '.git' for p in (*self.root.parents, *self.root.resolve().parents)}
        stack = ExitStack()
        self.addCleanup(stack.close)
        for context in (patch.object(os.path, 'lexists', side_effect=lambda p: p not in ancestors and lexists(p)),
                        redirect_stdout(self.output), redirect_stderr(self.output),
                        patch.object(setup, 'inspect', return_value=self.policy),
                        patch.object(setup, 'yes', side_effect=AssertionError('unexpected confirmation')),
                        patch.object(setup.getpass, 'getpass', side_effect=AssertionError('unexpected prompt')),
                        patch.object(subprocess, 'run', side_effect=self.run_command)):
            stack.enter_context(context)

    def run_command(self, args, **kwargs):
        self.assertEqual(kwargs['stderr'], subprocess.DEVNULL)
        self.assertNotIn('sentinel', repr(args))
        self.assertNotIn('env', kwargs)
        if args[:3] == ['gh', 'secret', 'list']:
            self.assertEqual(args[3:], ['--repo', setup.REPO, '--env', setup.ENV,
                                        '--json', 'name', '--jq', '.[].name'])
            return SimpleNamespace(stdout='\n'.join(self.remote).encode())
        if args[:3] == ['gh', 'secret', 'set']:
            self.assertEqual(args[4:], ['--repo', setup.REPO, '--env', setup.ENV])
            self.sent[args[3]] = kwargs['input']
            return SimpleNamespace(stdout=b'ignored-sentinel')
        self.assertEqual(args[:4], ['security', 'find-generic-password', '-s', 'synthetic-service'])
        if '-w' in args:
            self.assertEqual(kwargs['stdout'], subprocess.PIPE)
            return SimpleNamespace(stdout=b'keychain-sentinel\n')
        self.assertEqual(kwargs['stdout'], subprocess.DEVNULL)
        return SimpleNamespace(returncode=0)

    def tearDown(self):
        output = self.output.getvalue()
        for private in ('sentinel', str(self.root), 'synthetic-input', 'synthetic-service'):
            self.assertNotIn(private, output)
        self.assertEqual(set(self.root.iterdir()), {self.fixture, self.locations})

    def test_noninteractive_check(self):
        self.remote = ['APPLE_CERTIFICATE_PASSWORD']
        with patch.object(sys, 'platform', 'darwin'), patch.object(sys, 'stdin', io.StringIO()), \
                patch.object(sys, 'argv', ['setup', '--check', '--locations', str(self.locations)]), \
                patch.object(Path, 'read_bytes', side_effect=AssertionError('read during check')):
            self.assertEqual(setup.main(), 1)
        self.assertFalse(self.sent)
        self.assertFalse(any('-w' in call.args[0] for call in subprocess.run.call_args_list))
        lines = self.output.getvalue().splitlines()
        self.assertIn('ASC_API_KEY_ID found', lines)
        self.assertIn('ASC_API_KEY_P8 found', lines)
        self.assertIn('APPLE_CERTIFICATE_PASSWORD already set on GitHub', lines)
        self.assertTrue(lines[-1].startswith('Missing: '))
        self.assertIn('MAC_PROFILE_BASE64', lines[-1])
        self.assertNotIn('ASC_API_KEY_P8', lines[-1])
        self.assertNotIn('APPLE_CERTIFICATE_PASSWORD', lines[-1])

    def test_batch_approval_and_private_stdin(self):
        def confirm(prompt):
            self.assertIn('FIREBASE_HOSTING_JSON missing', self.output.getvalue())
            self.assertFalse(self.sent)
            return True
        setup.yes.side_effect = confirm
        with patch.object(tempfile, 'mkstemp', side_effect=AssertionError('temporary file')), \
                patch.object(tempfile, 'NamedTemporaryFile', side_effect=AssertionError('temporary file')):
            setup.setup(False, setup.read_locations(self.locations))
        setup.yes.assert_called_once()
        self.assertEqual(self.sent, {'ASC_API_KEY_P8': b'file-sentinel', 'ASC_API_KEY_ID': b'keychain-sentinel'})

    def test_skip_existing_only_uploads_missing_secrets(self):
        self.remote = [name for name in setup.SECRETS if name != 'ASC_API_KEY_P8']
        setup.yes.side_effect = [True]
        with patch.object(sys, 'platform', 'darwin'), patch.object(sys.stdin, 'isatty', return_value=True), \
                patch.object(sys, 'argv', ['setup', '--locations', str(self.locations), '--prompt', '--skip-existing']):
            self.assertEqual(setup.main(), 0)
        setup.yes.assert_called_once()
        self.assertEqual(self.sent, {'ASC_API_KEY_P8': b'file-sentinel'})
        self.assertFalse(any(call.args[0][0] == 'security' for call in subprocess.run.call_args_list))

    def test_replacements_require_individual_consent(self):
        self.remote = ['ASC_API_KEY_P8', 'ASC_API_KEY_ID']
        setup.yes.side_effect = [True, False, True]
        setup.setup(False, setup.read_locations(self.locations))
        self.assertEqual([c.args[0] for c in setup.yes.call_args_list[1:]],
                         ['Replace ASC_API_KEY_ID?', 'Replace ASC_API_KEY_P8?'])
        self.assertEqual(self.sent, {'ASC_API_KEY_P8': b'file-sentinel'})

    def test_decline_batch_does_not_read(self):
        setup.yes.side_effect = [False]
        with patch.object(Path, 'read_bytes', side_effect=AssertionError('premature read')):
            setup.setup(False, setup.read_locations(self.locations), prompt=True)
        self.assertFalse(self.sent)
        self.assertFalse(any('-w' in call.args[0] for call in subprocess.run.call_args_list))

    def test_missing_protection_is_separate(self):
        setup.inspect.return_value = (None, [])
        setup.yes.side_effect = [False, False]
        with self.assertRaises(RuntimeError):
            setup.setup(False, setup.read_locations(self.locations))
        self.assertEqual(setup.yes.call_count, 2)
        subprocess.run.assert_not_called()

    def test_hidden_input_only_for_plain_fields(self):
        setup.yes.side_effect = [True]
        setup.getpass.getpass.side_effect = lambda _: 'typed-sentinel'
        setup.setup(False, {}, prompt=True)
        self.assertEqual(set(self.sent), {k for k in setup.SECRETS if k.endswith(('_ID', '_PASSWORD'))})
        self.assertTrue(all(value == b'typed-sentinel' for value in self.sent.values()))
        with self.assertRaises(ValueError):
            setup.upload('ASC_API_KEY_P8', setup.PROMPT)

    def test_interactive_help_and_blank_input(self):
        self.assertEqual(set(setup.STEPS), set(setup.SECRETS))
        setup.getpass.getpass.side_effect = ['?', 'type', '']
        source = setup.ask_location('MSSTORE_CERTIFICATE_PASSWORD', False)
        self.assertIs(source, setup.PROMPT)
        self.assertFalse(setup.upload('MSSTORE_CERTIFICATE_PASSWORD', source))
        subprocess.run.assert_not_called()

    def test_reject_inline_values_and_unexpected_names(self):
        for text in ('[]', '{"unknown":"~/file"}', '{"ASC_API_KEY_ID":"inline-sentinel"}',
                     '{"ASC_API_KEY_ID":"keychain:"}', '{"ASC_API_KEY_ID":null}',
                     '{"ASC_API_KEY_ID":"~/a","ASC_API_KEY_ID":"~/b"}'):
            self.locations.write_text(text)
            with self.assertRaises(setup.InvalidLocations) as error:
                setup.read_locations(self.locations)
            self.assertNotIn('sentinel', str(error.exception))

    def test_checkout_and_symlinks_refused_before_read(self):
        with tempfile.TemporaryDirectory() as tmp:
            checkout = Path(tmp)
            marker = checkout / '.git'
            marker.touch()  # linked worktree
            inside = checkout / 'private.json'
            inside.write_text('{}')
            from_inside = checkout / 'link'
            from_inside.symlink_to(self.locations)
            outside = self.root / 'link'
            outside.symlink_to(inside)
            with patch.object(Path, 'read_text', side_effect=AssertionError('read before rejection')):
                for file in (inside, outside, from_inside):
                    with self.assertRaises(setup.InvalidLocations):
                        setup.read_locations(file)
                marker.unlink()
                marker.mkdir()
                with self.assertRaises(setup.InvalidLocations):
                    setup.read_locations(inside)
            outside.unlink()
