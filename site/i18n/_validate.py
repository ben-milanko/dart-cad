#!/usr/bin/env python3
"""Validate the site's i18n: locale key parity, HTML tag integrity, and that
every data-i18n key used in the pages exists in en.json (and vice versa)."""
import json, re, sys, os

HERE = os.path.dirname(os.path.abspath(__file__))
SITE = os.path.dirname(HERE)
en = json.load(open(os.path.join(HERE, 'en.json'), encoding='utf-8'))
en_keys = set(en)

# keys whose English value contains markup we must preserve
html_keys = {k: v for k, v in en.items() if '<' in v}
tag_re = re.compile(r'<[^>]+>')

def tags(s):
    # normalized multiset of tags (opening tag name + attributes, closing),
    # order-insensitive; whitespace inside a tag is collapsed.
    return sorted(re.sub(r'\s+', ' ', t) for t in tag_re.findall(s))

ok = True

# Keys referenced by the pages must exist in en.json; unused keys are flagged.
used = set()
marker = re.compile(r'data-i18n(?:-html)?="([^"]+)"|data-i18n-attr="([^"]+)"')
for name in sorted(os.listdir(SITE)):
    if not name.endswith('.html'):
        continue
    text = open(os.path.join(SITE, name), encoding='utf-8').read()
    for plain, attr in marker.findall(text):
        if plain:
            used.add(plain)
        else:
            used.update(p.split(':', 1)[1].strip() for p in attr.split(';') if ':' in p)
used.add('lang_label')  # read by i18n.js for the switcher's aria-label
missing = used - en_keys
unused = en_keys - used
if missing:
    ok = False
    print(f'[FAIL] en.json lacks keys used in HTML: {sorted(missing)}')
if unused:
    ok = False
    print(f'[FAIL] en.json has keys no page uses: {sorted(unused)}')

locales = ['ar','de','es','fr','hi','id','it','ja','ko','nl','pl','pt','ru','th','tr','uk','vi','zh','zh-Hant']
for loc in locales:
    path = os.path.join(HERE, loc + '.json')
    if not os.path.exists(path):
        print(f'[MISSING] {loc}.json'); ok = False; continue
    try:
        d = json.load(open(path, encoding='utf-8'))
    except Exception as e:
        print(f'[BADJSON] {loc}: {e}'); ok = False; continue
    problems = []
    miss = en_keys - set(d)
    extra = set(d) - en_keys
    if miss: problems.append(f'missing {len(miss)}: {sorted(miss)[:5]}')
    if extra: problems.append(f'extra {len(extra)}: {sorted(extra)[:5]}')
    for k, ev in html_keys.items():
        if k in d and tags(d[k]) != tags(ev):
            problems.append(f'tag-mismatch [{k}]: {tags(d[k])} != {tags(ev)}')
    empty = [k for k in d if not str(d[k]).strip()]
    if empty: problems.append(f'empty: {empty[:5]}')
    # untranslated: identical to English (allow short brand-only strings)
    same = [k for k in d if k in en and d[k] == en[k] and len(en[k]) > 12 and '<' not in en[k]]
    if problems:
        ok = False
        print(f'[FAIL] {loc}: ' + ' | '.join(problems))
    else:
        note = f' (note: {len(same)} values identical to EN: {same[:4]})' if same else ''
        print(f'[ok]   {loc}: {len(d)} keys, tags intact{note}')

print('\nRESULT:', 'ALL GOOD' if ok else 'PROBLEMS FOUND')
sys.exit(0 if ok else 1)
