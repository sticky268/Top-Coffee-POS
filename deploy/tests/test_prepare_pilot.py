import hashlib
import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch
import zipfile

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import prepare_pilot as pilot


class PilotPackTest(unittest.TestCase):
    def test_preview_is_unconfigured(self):
        files = pilot.render('', '', '')
        self.assertTrue(json.loads(files['review.json'])['preview'])
        self.assertIn('https://api.example.invalid/api/v1', files['android/defines.json'])
        self.assertFalse(json.loads(files['server/backup.example.json'])['closed_window_approved'])
        with self.assertRaises(ValueError):
            pilot.render('api.shop.cafe', '', '')

    def test_candidate_matches_across_services_and_cannot_replace_existing_file(self):
        files = pilot.render('api.shop.cafe', 'cafe.shop.pos', 'a' * 40)
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / 'review.zip'
            pilot.write_pack(path, files)
            with self.assertRaises(FileExistsError):
                pilot.write_pack(path, {})
            with zipfile.ZipFile(path) as archive:
                meta = json.loads(archive.read('review.json'))
                self.assertFalse(meta['preview'])
                self.assertFalse(meta['approved_for_deployment'])
                self.assertEqual(set(archive.namelist()), set(meta['sha256']) | {'review.json'})
                for name, digest in meta['sha256'].items():
                    self.assertEqual(hashlib.sha256(archive.read(name)).hexdigest(), digest)
        self.assertEqual(json.loads(files['server/backup.example.json'])['commit'], meta['commit'])
        self.assertIn('APP_URL=https://api.shop.cafe\n', files['server/production.env.example'])
        self.assertIn('server_name api.shop.cafe;', files['server/nginx.conf.example'])
        self.assertIn('https://api.shop.cafe/api/v1/operations/health', files['monitor/monitor.example.json'])
        self.assertEqual(json.loads(files['android/defines.json']),
                         {'FLAVOR': 'prod', 'API_BASE_URL': 'https://api.shop.cafe/api/v1'})
        self.assertEqual(files['android/gradle.properties.example'], 'POS_APPLICATION_ID=cafe.shop.pos\n')

    def test_rejects_sample_values_and_config_injection(self):
        for host in ['127.0.0.1', 'localhost', 'api.example.invalid', 'api.example.com',
                     'https://host.cafe', 'host.cafe/path', 'host.cafe; return 200', 'host.cafe\nAPP_DEBUG=true']:
            with self.subTest(host=host), self.assertRaises(ValueError):
                pilot.render(host, 'cafe.shop.pos', 'b' * 40)
        for package in ['', 'com.example.test', 'app', 'a.3pos', 'a.b\nsecret=x']:
            with self.subTest(package=package), self.assertRaises(ValueError):
                pilot.render('api.shop.cafe', package, 'b' * 40)

    def test_dirty_checkout_cannot_claim_a_commit(self):
        with patch.object(pilot.subprocess, 'check_output', return_value=' M changed'):
            with self.assertRaisesRegex(ValueError, 'clean'):
                pilot.candidate()
