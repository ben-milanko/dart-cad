"""Stage store metadata and rendered screenshots. Does not upload anything.

From the repository root, run
  fvm dart tool/compose_marketing.dart --locales all --output output/launch/shots
  python3 tool/release/store_assets.py
"""
from pathlib import Path
import re
from shutil import copy2, copytree
import struct
from subprocess import run

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / 'app/fastlane/metadata'
SHOTS = ROOT / 'output/launch/shots'
OUT = ROOT / 'output/launch/store-assets'
SIZES = {'android': (1080, 1920), 'ios': (1320, 2868),
         'ipad': (2064, 2752), 'macos': (2880, 1800)}


def stage_images(locale, platform, dest):
    src = SHOTS / platform
    if locale != 'en':
        src /= locale
    files = sorted(src.glob('*.png'))
    if len(files) != 5:
        raise ValueError(f'Expected 5 captures in {src}, got {len(files)}')
    dest.mkdir(parents=True, exist_ok=True)
    for file in files:
        with file.open('rb') as stream:
            header = stream.read(24)
        if (header[:8] != b'\x89PNG\r\n\x1a\n' or
                struct.unpack('>II', header[16:24]) != SIZES[platform]):
            raise ValueError(f'Unexpected dimensions in {file}')
        copy2(file, dest / f'{platform}-{file.name}')


def main():
    run(['python3', 'tool/check_store_metadata.py'], cwd=ROOT, check=True)
    # Match the caption codes and Apple / Play codes documented with the copy.
    table = (SOURCE / 'README.md').read_text()
    locales = re.findall(r'^\| (\w+) +\| [^|]+\| ([^ |]+) +\| ([^ |]+) +\|$', table, re.M)
    if len(locales) != 21 or len(set(t[0] for t in locales)) != 21:
        raise ValueError('Expected 21 distinct locale mappings')
    for caption, apple, play in locales:
        if apple != '—':
            copytree(SOURCE / 'ios' / apple, OUT / 'apple/metadata' / apple,
                     dirs_exist_ok=True)
            for platform in ('ios', 'ipad', 'macos'):
                folder = 'mac' if platform == 'macos' else 'ios'
                stage_images(caption, platform, OUT / 'apple' / folder / apple)
        play_path = OUT / 'play' / play
        copytree(SOURCE / 'android' / play, play_path, dirs_exist_ok=True)
        images = play_path / 'images'
        stage_images(caption, 'android', images / 'phoneScreenshots')
        copy2(ROOT / 'doc/feature-graphic.png', images / 'featureGraphic.png')
        copy2(ROOT / 'app/web/icons/Icon-maskable-512.png', images / 'icon.png')
    print(f'Staged 20 Apple and 21 Play listings in {OUT}')


if __name__ == '__main__':
    main()
