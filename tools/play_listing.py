"""Prepare the first Play listing. Never roll out a release or replace existing artwork."""
import argparse
import hashlib
import os
from pathlib import Path
import struct
import time
from urllib.parse import quote

from check_play_access import PlayError, Publisher

ROOT = Path(__file__).resolve().parents[1] / 'docs/play/1.5.0/listing'
LOCALES = ('de-DE', 'en-US')
LIMITS = {'title': 30, 'shortDescription': 80, 'fullDescription': 4000}
UNSENT = ':commit?changesNotSentForReview=true&changesInReviewBehavior=ERROR_IF_IN_REVIEW'


def read_assets():
    result = {}
    for language in LOCALES:
        folder = ROOT / language
        copy = {}
        for field, limit in LIMITS.items():
            value = (folder / (field + '.txt')).read_text(encoding='utf-8').strip()
            if not 0 < len(value) <= limit:
                raise ValueError(f'Check {language} {field} length')
            copy[field] = value
        images = {}
        for kind, files, count, size in [
            ('icon', [ROOT / 'icon.png'], 1, (512, 512, 8, 6)),
            ('featureGraphic', [ROOT / 'feature.png'], 1, (1024, 500, 8, 2)),
            ('phoneScreenshots', sorted((folder / 'phone').glob('*.png')), 6, (1080, 1920, 8, 2)),
            ('wearScreenshots', sorted((folder / 'wear').glob('*.png')), 4, (480, 480, 8, 2)),
        ]:
            if len(files) != count:
                raise ValueError(f'Check {language} {kind} count')
            photos = {}
            for file in files:
                data = file.read_bytes()
                if (not data.startswith(b'\x89PNG\r\n\x1a\n') or
                        struct.unpack('>IIBB', data[16:26]) != size or
                        len(data) > (1024**2 if kind == 'icon' else 8 * 1024**2)):
                    raise ValueError(f'Check PNG format, dimensions and size of {file}')
                photos[hashlib.sha256(data).hexdigest()] = data
            if len(photos) != count:
                raise ValueError(f'Duplicate {language} {kind}')
            images[kind] = photos
        result[language] = copy, images
    return result


def image_hashes(client, target):
    images = client.request('GET', target).get('images', [])
    return [image.get('sha256', '').lower() for image in images]


def upload_image(client, target, previous, digest, data):
    # A failed POST may have appended a screenshot. Reconcile before retrying.
    for delay in (3, 10, 25, None):
        try:
            response = client.request('POST', target + '?uploadType=media', data)
            if response['image']['sha256'].lower() != digest:
                raise RuntimeError('Unexpected uploaded image checksum')
            return
        except PlayError as error:
            if error.status not in (500, 502, 503, 504) or delay is None:
                raise
            print(f'Image {len(previous)+1}: HTTP {error.status}, checking state in {delay}s.')
            time.sleep(delay)
            current = image_hashes(client, target)
            if current == previous + [digest]:
                return
            if current != previous:
                raise RuntimeError('Image order changed during upload. Discarding edit.') from error


def verify_saved(client, assets):
    """Read back the committed listing in a fresh edit without changing it."""
    edit = '/' + quote(client.request('POST', '', {})['id'], safe='')
    try:
        path = edit + '/listings'
        listings = {row['language']: row for row in client.request('GET', path).get('listings', [])}
        for locale, (copy, artwork) in assets.items():
            saved = listings.get(locale, {})
            for key, value in copy.items():
                if saved.get(key, '').replace('\r\n', '\n') != value:
                    raise RuntimeError(f'Check saved {locale} {key} in Play Console')
            for kind, photos in artwork.items():
                hashes = image_hashes(client, f'{path}/{locale}/{kind}')
                if hashes != list(photos):
                    raise RuntimeError(f'Check saved {locale} {kind} in Play Console')
            print(f'Confirmed {locale} text and all {sum(map(len, artwork.values()))} images in order.')
    finally:
        client.request('DELETE', edit)


def stage(client, assets, save=False):
    edit = '/' + quote(client.request('POST', '', {})['id'], safe='')
    try:
        tracks = client.request('GET', edit + '/tracks').get('tracks', [])
        blocked = []
        for track in tracks:
            for release in track.get('releases', []):
                name, status = track['track'], release.get('status')
                print(name, status, release.get('versionCodes'))
                if status == 'completed' and name in ('internal', 'wear:internal'):
                    continue
                if status != 'draft':
                    blocked.append(name)
        if blocked:
            raise RuntimeError('Check non-draft releases in Play Console: ' + ', '.join(blocked))
        default = client.request('GET', edit + '/details')['defaultLanguage']
        if default not in assets:
            raise RuntimeError(f'Check the default language in Play Console ({default}).')
        listings = edit + '/listings'
        current = {item['language']: item for item in
                   client.request('GET', listings).get('listings', [])}
        changed = False
        for locale in sorted(assets, key=lambda lang: lang != default):
            copy, artwork = assets[locale]
            path = listings + '/' + locale
            old = current.get(locale, {})
            if any(old.get(k) != v for k, v in copy.items()):
                print('Preparing text', locale)
                client.request('PUT', path, {**old, 'language': locale, **copy})
                changed = True
            for kind, photos in artwork.items():
                target = path + '/' + kind
                hashes = image_hashes(client, target)
                print(locale, kind, len(hashes), 'present,', len(photos), 'expected')
                if hashes != list(photos)[:len(hashes)]:
                    raise RuntimeError(f'Different artwork already exists for {locale} {kind}. '
                                       'No existing files will be removed.')
                for digest, data in list(photos.items())[len(hashes):]:
                    upload_image(client, target, hashes, digest, data)
                    hashes.append(digest)
                    changed = True
                if image_hashes(client, target) != list(photos):
                    raise RuntimeError(f'Check image order for {locale} {kind} before saving')
        if changed:
            client.request('POST', edit + ':validate')
            if save:
                client.request('POST', edit + UNSENT)
                edit = None
                print('Saved with changesNotSentForReview=true. No track updates.')
        else:
            print('Listing text and artwork already match.')
    finally:
        if edit is not None:
            client.request('DELETE', edit)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--save-draft', action='store_true')
    args = parser.parse_args()
    client = Publisher(os.environ['GOOGLE_PLAY_ACCESS_TOKEN'])
    assets = read_assets()
    stage(client, assets, args.save_draft)
    if args.save_draft:
        verify_saved(client, assets)
