"""Merge l10n_parts/<area>_{zh,en}.json into lib/l10n/app_{zh,en}.arb, then run gen-l10n.

Usage (from app/): python3 l10n_parts/merge.py
Fails on duplicate keys or keys missing in one language.
"""
import glob, json, os, subprocess, sys, tempfile

here = os.path.dirname(os.path.abspath(__file__))
app = os.path.dirname(here)
merged = {'zh': {}, 'en': {}}
owner = {}
for lang in ('zh', 'en'):
    for path in sorted(glob.glob(os.path.join(here, f'*_{lang}.json'))):
        part = json.load(open(path, encoding='utf-8'))
        for key, value in part.items():
            if key in merged[lang]:
                sys.exit(f'duplicate key {key} in {path} (also in {owner[(lang, key)]})')
            merged[lang][key] = value
            owner[(lang, key)] = path
zh_keys = {k for k in merged['zh'] if not k.startswith('@')}
en_keys = {k for k in merged['en'] if not k.startswith('@')}
if zh_keys != en_keys:
    sys.exit(f'missing en: {sorted(zh_keys - en_keys)[:20]} missing zh: {sorted(en_keys - zh_keys)[:20]}')
for lang in ('zh', 'en'):
    data = {'@@locale': lang, **merged[lang]}
    target = os.path.join(app, 'lib', 'l10n', f'app_{lang}.arb')
    fd, tmp = tempfile.mkstemp(dir=os.path.dirname(target))
    with os.fdopen(fd, 'w', encoding='utf-8') as f:
        json.dump(data, f, ensure_ascii=False, indent=2)
        f.write('\n')
    os.replace(tmp, target)
subprocess.run(['flutter', 'gen-l10n'], cwd=app, check=True, stdout=subprocess.DEVNULL)
print(f'{len(zh_keys)} keys merged')
