import hashlib
import unittest
from unittest.mock import Mock, patch
from check_play_access import PlayError, Publisher, PACKAGE
from play_listing import read_assets, stage, upload_image, verify_saved


class Store:
    def __init__(self, status='draft', existing=False, track='internal'):
        self.calls = []
        self.status = status
        self.existing = existing
        self.track = track
        self.images = {}

    def request(self, method, path, body=None):
        self.calls.append((method, path))
        if not path:
            return {'id': 'temp'}
        if path.endswith('/tracks'):
            return {'tracks': [{'track': self.track, 'releases': [{'status': self.status}]}]}
        if path.endswith('/details'):
            return {'defaultLanguage': 'de-DE'}
        if path.endswith('/listings'):
            return {'listings': [{'language': 'de-DE', 'video': 'preserve'}]}
        if isinstance(body, bytes):
            image = {'sha256': hashlib.sha256(body).hexdigest()}
            self.images.setdefault(path.split('?')[0], []).append(image)
            return {'image': image}
        if method == 'PUT' and path.endswith('/de-DE'):
            if body.get('video') != 'preserve':
                raise AssertionError('video lost')
        if self.existing and path.endswith('/icon'):
            return {'images': [{'sha256': 'existing'}]}
        return {'images': self.images.get(path, [])}


class ListingTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.assets = read_assets()

    def test_validate_only(self):
        store = Store()
        stage(store, self.assets)
        self.assertEqual(store.calls[-2:], [('POST', '/temp:validate'), ('DELETE', '/temp')])
        self.assertFalse(any(':commit' in path for _, path in store.calls))

    @patch('play_listing.time.sleep')
    def test_server_error_reconciles_before_retry(self, sleep):
        for present in (False, True):
            client = Mock()
            image = {'sha256': 'abc'}
            client.request.side_effect = [
                PlayError(500, 'unknown outcome'),
                {'images': [image] if present else []},
                {'image': image},
            ]
            upload_image(client, '/images', [], 'abc', b'bytes')
            self.assertEqual(client.request.call_count, 2 if present else 3)
            self.assertEqual(client.request.call_args_list[1].args, ('GET', '/images'))

    @patch('play_listing.time.sleep')
    def test_no_retry_for_forbidden_or_conflicting_upload(self, sleep):
        for status in (403, 503):
            client = Mock()
            client.request.side_effect = [PlayError(status, 'failed'), {'images': [{'sha256': 'other'}]}]
            with self.assertRaises(RuntimeError):
                upload_image(client, '/images', [], 'abc', b'bytes')
            self.assertEqual(client.request.call_count, 1 if status == 403 else 2)

    def test_readback_checks_order_and_cleans_up(self):
        assets = self.assets

        class Saved(Store):
            def request(self, method, path, body=None):
                result = super().request(method, path, body)
                if path.endswith('/listings'):
                    return {'listings': [dict(copy, language=lang)
                                         for lang, (copy, _) in assets.items()]}
                if '/listings/' in path:
                    lang, kind = path.split('/')[-2:]
                    keys = list(assets[lang][1][kind])
                    if self.existing:
                        keys.reverse()
                    return {'images': [{'sha256': key} for key in keys]}
                return result

        store = Saved()
        verify_saved(store, assets)
        store.existing = True
        with self.assertRaisesRegex(RuntimeError, 'phoneScreenshots'):
            verify_saved(store, assets)
        self.assertEqual(store.calls.count(('DELETE', '/temp')), 2)
        self.assertFalse(any(method == 'PUT' or (method == 'POST' and path)
                             for method, path in store.calls))

    def test_save(self):
        store = Store()
        stage(store, self.assets, True)
        self.assertEqual(store.calls[-2:], [('POST', '/temp:validate'),
                         ('POST', '/temp:commit?changesNotSentForReview=true&changesInReviewBehavior=ERROR_IF_IN_REVIEW')])
        self.assertEqual(sum('uploadType=media' in path for _, path in store.calls), 24)
        self.assertFalse(any(method != 'GET' and '/tracks' in path for method, path in store.calls))

    def test_internal_testers_can_have_an_older_build(self):
        for name in ('internal', 'wear:internal'):
            store = Store('completed', track=name)
            stage(store, self.assets, True)
            self.assertIn('changesNotSentForReview=true', store.calls[-1][1])
            self.assertFalse(any(method != 'GET' and '/tracks' in path for method, path in store.calls))

    def test_abort(self):
        for store in [Store('completed', track='production'), Store('completed', track='beta'),
                      Store('completed', track='wear:production'), Store('inProgress'), Store(existing=True)]:
            with self.assertRaises(RuntimeError):
                stage(store, self.assets, True)
            self.assertEqual(store.calls[-1], ('DELETE', '/temp'))
            self.assertFalse(any(':commit' in path for _, path in store.calls))

    @patch('check_play_access.urllib.request.urlopen')
    def test_upload_url(self, urlopen):
        urlopen.return_value.__enter__.return_value.read.return_value = b'{}'
        Publisher('test').request('POST', '/edit/listings/de-DE/icon?uploadType=media', b'png')
        request = urlopen.call_args.args[0]
        self.assertEqual(request.full_url, 'https://androidpublisher.googleapis.com/upload/'
                         f'androidpublisher/v3/applications/{PACKAGE}/edits/edit/listings/de-DE/icon?uploadType=media')
        self.assertEqual(request.data, b'png')
        self.assertEqual(request.get_header('Content-type'), 'image/png')


if __name__ == '__main__':
    unittest.main()
