"""Merge l10n_parts/<area>_<lang>.json into lib/l10n/app_<lang>.arb, then run gen-l10n.

Usage (from app/): python3 l10n_parts/merge.py [--strict]
Simplified Chinese (zh) is the template and English is required. Every other language
needs a fragment for each area and exactly the template's keys; an incomplete language
is skipped with a warning, or fails the run with --strict. Fails on duplicate keys.
"""
import glob, json, os, re, subprocess, sys, tempfile

LANGS = ['zh', 'en', 'zh_Hant', 'ja', 'ko', 'es', 'fr', 'de', 'pt', 'ru', 'vi', 'th']
strict = '--strict' in sys.argv[1:]
here = os.path.dirname(os.path.abspath(__file__))


def skip(lang, reason):
    if strict or lang in ('zh', 'en'):
        sys.exit(f'{lang}: {reason}')
    print(f'warning: skipping {lang}: {reason}', file=sys.stderr)

app = os.path.dirname(here)


def fragments(lang):
    # `*_zh.json` must not pick up `*_zh_Hant.json`; area names never end in a language code.
    paths = glob.glob(os.path.join(here, f'*_{lang}.json'))
    return sorted(p for p in paths if os.path.basename(p)[: -len(f'_{lang}.json')] in areas)


areas = sorted(
    os.path.basename(p)[: -len('_zh.json')]
    for p in glob.glob(os.path.join(here, '*_zh.json'))
)
merged, owner = {}, {}
for lang in LANGS:
    paths = fragments(lang)
    if not paths:
        continue
    found = {os.path.basename(p)[: -len(f'_{lang}.json')] for p in paths}
    if found != set(areas):
        skip(lang, f'missing areas {sorted(set(areas) - found)}')
        continue
    merged[lang] = {}
    for path in paths:
        for key, value in json.load(open(path, encoding='utf-8')).items():
            if key in merged[lang]:
                sys.exit(f'duplicate key {key} in {path} (also in {owner[(lang, key)]})')
            merged[lang][key] = value
            owner[(lang, key)] = path

template = {k for k in merged['zh'] if not k.startswith('@')}
for lang, messages in list(merged.items()):
    keys = {k for k in messages if not k.startswith('@')}
    if keys != template:
        skip(lang, f'missing {sorted(template - keys)[:20]} extra {sorted(keys - template)[:20]}')
        del merged[lang]

# 韩文按空格分词换行（和 iOS、三星系统一致）；Flutter 默认会在任意两个音节之间换行，
# 所以生成时在相邻音节之间插入不可见的 U+2060 WORD JOINER。片段里保持原样。
HANGUL_PAIR = re.compile(r'(?<=[\uac00-\ud7a3])(?=[\uac00-\ud7a3])')


def keep_korean_words(value):
    return HANGUL_PAIR.sub('\u2060', value) if isinstance(value, str) else value


for lang, messages in merged.items():
    if lang == 'ko':
        messages = {k: keep_korean_words(v) for k, v in messages.items()}
    data = {'@@locale': lang, **messages}
    target = os.path.join(app, 'lib', 'l10n', f'app_{lang}.arb')
    fd, tmp = tempfile.mkstemp(dir=os.path.dirname(target))
    with os.fdopen(fd, 'w', encoding='utf-8') as f:
        json.dump(data, f, ensure_ascii=False, indent=2)
        f.write('\n')
    os.replace(tmp, target)
subprocess.run(['flutter', 'gen-l10n'], cwd=app, check=True, stdout=subprocess.DEVNULL)
print(f'{len(template)} keys merged for {", ".join(merged)}')
