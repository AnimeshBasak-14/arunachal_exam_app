"""Build the data files for the partner review site from the preprocessed bank.

usage: python arunachal_exam_app/scripts/build_review_site.py Data/processed Data/review_site

Writes <site>/questions.json (one record per line, only questions that are not
publishable yet) and copies the images those questions use to <site>/img/.
index.html in <site> is hand-written and is not touched.
"""
import csv
import json
import os
import re
import shutil
import sys

src, site = sys.argv[1], sys.argv[2]
os.makedirs(site, exist_ok=True)

rows = list(csv.DictReader(open(os.path.join(src, 'questions_clean.csv'), encoding='utf-8-sig')))
queue = [r for r in rows if r['publishable'] != 'YES']

ID_OK = re.compile(r'^[A-Za-z0-9_\-.~:@+]{1,200}$')
out, used, short = [], [], {}
for r in queue:
    qid = r['question_id']
    if not ID_OK.match(qid):
        sys.exit(f'question_id not usable as a database id: {qid!r}')

    def img(col):
        f = r.get(col + '_file', '')
        if not f:
            return ''
        if f not in short:
            short[f] = f'i/{len(short) + 1:03d}.{f.rsplit(".", 1)[1]}'
            used.append(f)
        return short[f]

    rec = {
        'id': qid,
        'paper': r['paper_id'],
        'title': r['paper_title'] or r['exam_name'],
        'exam': r['exam_name'],
        'board': r['board'],
        'year': r['year'],
        'code': r['paper_code'],
        'set': r['booklet_series'],
        'shift': r['shift_session'],
        'subj': r['subject'],
        'topic': ' / '.join(x for x in (r['topic'], r['sub_topic']) if x),
        'no': r['question_number'],
        'lang': r['language'],
        'passage': r['passage_text'],
        'q': r['question_text'],
        'qimg': img('question_image_url'),
        'opts': [r['option_' + k] for k in 'abcd'],
        'oimg': [img(f'option_{k}_image') for k in 'abcd'],
        'key': r['correct_answer'].strip().lower(),
        'off': r['official_answer'],
        'disputed': r['is_disputed'] == 'YES',
        'sol': r['solution_text'],
        'simg': img('solution_image_url'),
        'status': r['review_status'],
        'reasons': r['review_reasons'],
        'notes': r['admin_notes'],
        'qc': r['qc_flags'],
        'dup': r['duplicate_of'],
    }
    out.append({k: v for k, v in rec.items() if v not in ('', False, None)})

out.sort(key=lambda x: (x['paper'], int(x['no']) if x.get('no', '').isdigit() else 9999, x['id']))
with open(os.path.join(site, 'questions.json'), 'w', encoding='utf-8') as f:
    f.write('[\n' + ',\n'.join(json.dumps(x, ensure_ascii=False) for x in out) + '\n]\n')

shutil.rmtree(os.path.join(site, 'i'), ignore_errors=True)
os.makedirs(os.path.join(site, 'i'))
for name in used:
    shutil.copy2(os.path.join(src, 'images', name), os.path.join(site, short[name]))
with open(os.path.join(site, 'image_names.csv'), 'w', encoding='utf-8') as f:
    f.write('served_as,source_file\n' + ''.join(f'{short[n]},{n}\n' for n in used))

print('questions', len(out), 'images', len(set(used)),
      'json bytes', os.path.getsize(os.path.join(site, 'questions.json')))
