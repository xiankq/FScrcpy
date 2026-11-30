"""Check one language's fragments without touching lib/l10n: python3 l10n_parts/check_lang.py <lang>

Verifies every area has <area>_<lang>.json with exactly the English keys, then runs
gen-l10n in a temporary project (template = current Simplified Chinese fragments)
so ICU syntax and placeholders are validated. Safe to run in parallel for different languages.
"""
import glob, json, os, shutil, subprocess, sys, tempfile

here = os.path.dirname(os.path.abspath(__file__))
lang = sys.argv[1] if len(sys.argv) == 2 else sys.exit(__doc__)
areas = sorted(os.path.basename(p)[: -len('_zh.json')] for p in glob.glob(os.path.join(here, '*_zh.json')))


def load(area, code):
    path = os.path.join(here, f'{area}_{code}.json')
    if not os.path.exists(path):
        sys.exit(f'missing {os.path.basename(path)}')
    return json.load(open(path, encoding='utf-8'))


problems = []
template, messages = {}, {}
for area in areas:
    zh, en, ours = load(area, 'zh'), load(area, 'en'), load(area, lang)
    template.update(zh)
    expected = {k for k in en if not k.startswith('@')}
    got = {k for k in ours if not k.startswith('@')}
    if expected - got:
        problems.append(f'{area}: missing {sorted(expected - got)}')
    if got - expected:
        problems.append(f'{area}: unknown {sorted(got - expected)}')
    messages.update({k: v for k, v in ours.items() if not k.startswith('@')})
if problems:
    sys.exit('\n'.join(problems))

work = tempfile.mkdtemp(prefix=f'l10n-{lang}-')
try:
    arb = os.path.join(work, 'arb')
    os.makedirs(arb)
    json.dump({'@@locale': 'zh', **template}, open(os.path.join(arb, 'app_zh.arb'), 'w', encoding='utf-8'), ensure_ascii=False)
    json.dump({'@@locale': lang, **messages}, open(os.path.join(arb, f'app_{lang}.arb'), 'w', encoding='utf-8'), ensure_ascii=False)
    open(os.path.join(work, 'pubspec.yaml'), 'w').write(
        'name: l10n_check\nenvironment:\n  sdk: ^3.0.0\ndependencies:\n  flutter:\n    sdk: flutter\n'
        '  flutter_localizations:\n    sdk: flutter\n  intl: any\nflutter:\n  generate: true\n')
    open(os.path.join(work, 'l10n.yaml'), 'w').write(
        'arb-dir: arb\ntemplate-arb-file: app_zh.arb\noutput-dir: out\nnullable-getter: false\n')
    result = subprocess.run(['flutter', 'gen-l10n'], cwd=work, capture_output=True, text=True)
    if result.returncode != 0:
        sys.exit(result.stdout + result.stderr)
    print(f'{lang}: {len(messages)} messages OK')
finally:
    shutil.rmtree(work, ignore_errors=True)
