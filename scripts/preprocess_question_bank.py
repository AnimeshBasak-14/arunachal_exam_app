"""
Preprocess the master question bank for import.

Reads the Clean_Master tab of the master workbook, applies the hand-checked
fixes in question_bank_fixes.json, cleans text, downloads every image from
Google Drive under a stable name, and writes:

  <out>/questions_clean.csv     every question, all columns, plus checks
  <out>/import_ready.xlsx       'Questions' sheet in the excel_to_supabase.py format
  <out>/review_queue.csv        questions a person must look at, with the reason
  <out>/images/<question_id>__<column>.<ext>
  <out>/report.txt              counts

Nothing is uploaded anywhere. Run:
  python scripts/preprocess_question_bank.py "Data/Arunachal_Exam_Master_Question_Bank_Template .xlsx" Data/processed
Add --no-images to skip downloading.
"""
import argparse
import collections
import csv
import hashlib
import json
import os
import re
import time
import unicodedata
import urllib.request

import openpyxl

HERE = os.path.dirname(os.path.abspath(__file__))
IMAGE_COLS = ['question_image_url', 'passage_image_url', 'solution_image_url',
              'option_a_image', 'option_b_image', 'option_c_image', 'option_d_image']
# Clean_Master status -> questions.review_status allowed by the database
STATUS_MAP = {'APPROVED': 'approved', 'NEEDS_REVIEW': 'flagged', 'DRAFT': 'unreviewed'}


def cell(v):
    if v is None:
        return ''
    if isinstance(v, float) and v.is_integer():
        return str(int(v))
    return str(v)


def clean_text(s):
    s = unicodedata.normalize('NFC', s or '')
    s = s.replace(' ', ' ').replace('​', '').replace('\r\n', '\n').replace('\r', '\n')
    s = re.sub(r'[ \t]+', ' ', s)
    s = re.sub(r' *\n *', '\n', s)
    return s.strip()


def clean_option(s):
    s = clean_text(s)
    return re.sub(r'^`+', '', s).strip()          # stray backtick from a formula paste


def clean_stem(s):
    s = clean_text(s)
    return re.sub(r'^[.•·]+\s*(?=[A-Za-z])', '', s)   # ".Which of..." -> "Which of..."


def opt_key(s):
    # identical-option check: case/space-insensitive but keeps signs and symbols
    return re.sub(r'\s+', '', unicodedata.normalize('NFKC', s or '').lower())


def text_key(s):
    return re.sub(r'[^a-z0-9]+', ' ', unicodedata.normalize('NFKC', s or '').lower()).strip()


def drive_id(url):
    m = re.search(r'/d/([A-Za-z0-9_-]{20,})', url) or re.search(r'[?&]id=([A-Za-z0-9_-]{20,})', url)
    return m.group(1) if m else None


def download(url, dest_base, cache):
    """Fetch an image once per source file; returns (filename, sha256, bytes) or raises."""
    fid = drive_id(url)
    src = f'https://drive.google.com/uc?export=download&id={fid}' if fid else url
    if src not in cache:
        last = None
        for attempt in range(4):
            try:
                req = urllib.request.Request(src, headers={'User-Agent': 'Mozilla/5.0'})
                with urllib.request.urlopen(req, timeout=60) as r:
                    cache[src] = r.read()
                break
            except Exception as e:      # network hiccup or Drive throttling
                last = e
                time.sleep(2 * (attempt + 1))
        else:
            raise RuntimeError(f'download failed: {last}')
    data = cache[src]
    ext = ('png' if data[:8] == b'\x89PNG\r\n\x1a\n' else 'jpg' if data[:3] == b'\xff\xd8\xff'
           else 'gif' if data[:4] == b'GIF8' else 'webp' if data[8:12] == b'WEBP' else None)
    if not ext:
        raise RuntimeError('not an image (is the Drive file shared with "anyone with the link"?)')
    name = f'{os.path.basename(dest_base)}.{ext}'
    with open(f'{dest_base}.{ext}', 'wb') as f:
        f.write(data)
    return name, hashlib.sha256(data).hexdigest(), len(data)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('workbook')
    ap.add_argument('out')
    ap.add_argument('--fixes', default=os.path.join(HERE, 'question_bank_fixes.json'))
    ap.add_argument('--no-images', action='store_true')
    args = ap.parse_args()

    fixes = json.load(open(args.fixes, encoding='utf-8'))
    wb = openpyxl.load_workbook(args.workbook, read_only=True, data_only=True)
    it = wb['Clean_Master'].iter_rows(values_only=True)
    header = [cell(c).strip() for c in next(it)]
    rows = []
    for r in it:
        row = {h: cell(v) for h, v in zip(header, r)}
        if row.get('question_id'):
            rows.append(row)
    by_id = {r['question_id']: r for r in rows}
    unknown = [q for sect in ('answers', 'review', 'question_text', 'remove_images')
               for q in fixes.get(sect, {}) if q not in by_id]
    if unknown:
        raise SystemExit(f'Fix file names questions that are not in Clean_Master: {unknown}')

    os.makedirs(args.out, exist_ok=True)
    img_dir = os.path.join(args.out, 'images')
    os.makedirs(img_dir, exist_ok=True)

    review = collections.defaultdict(list)
    applied = collections.Counter()

    for r in rows:
        q = r['question_id']
        for k in ('question_text', 'passage_text', 'solution_text'):
            r[k] = clean_stem(r[k]) if k == 'question_text' else clean_text(r[k])
        for k in 'abcd':
            r['option_' + k] = clean_option(r['option_' + k])
        r['correct_answer'] = r['correct_answer'].strip().lower()

        fx = fixes['answers'].get(q)
        if fx:
            if r['correct_answer'] != fx['answer']:
                applied['answer_changed' if r['correct_answer'] else 'answer_filled'] += 1
            r['correct_answer'] = fx['answer']
            for k in ('question_text', 'option_a', 'option_b', 'option_c', 'option_d'):
                if k in fx:
                    r[k] = fx[k]
            note = fx.get('note') or fx.get('review')
            r['admin_notes'] = (r['admin_notes'] + ' | ' if r['admin_notes'] else '') + f'2026-12-07 review: {note}'
            if fx.get('review'):
                review[q].append(fx['review'])
        if q in fixes.get('question_text', {}):
            r['question_text'] = fixes['question_text'][q]
            applied['stem_added'] += 1
        for col in fixes.get('remove_images', {}).get(q, []):
            r[col] = ''
            applied['wrong_image_removed'] += 1
        if q in fixes['review']:
            review[q].append(fixes['review'][q])

    # --- checks every row must pass to be publishable ---
    texts = collections.defaultdict(list)
    for r in rows:
        q = r['question_id']
        opts = [r['option_' + k] for k in 'abcd']
        oimg = [r[f'option_{k}_image'] for k in 'abcd']
        if r['correct_answer'] not in ('a', 'b', 'c', 'd'):
            review[q].append('No answer key.')
        if not r['question_text'] and not r['question_image_url']:
            review[q].append('No question text and no image.')
        blank = [k for k, o, im in zip('abcd', opts, oimg) if not o and not im]
        if blank:
            review[q].append(f'Blank option(s): {", ".join(blank)}.')
        filled = [opt_key(o) for o in opts if o]
        if len(set(filled)) < len(filled):
            review[q].append('Two options are identical.')
        if re.search(r'\b\d{1,2}:\d{2}:\d{2}\s?(AM|PM)?\b|\d{4}-\d{2}-\d{2} 00:00', ' '.join(opts)):
            review[q].append('Option looks like an Excel date/time conversion.')
        if len(text_key(r['question_text'])) > 30 and not r['group_id']:
            texts[text_key(r['question_text']) + '|' + '|'.join(sorted(opt_key(o) for o in opts))].append(q)

    dup_of = {}
    for ids in texts.values():
        for q in ids[1:]:
            dup_of[q] = ids[0]

    # --- images ---
    cache, img_fail = {}, 0
    if not args.no_images:
        for r in rows:
            for col in IMAGE_COLS:
                url = r[col]
                if not url:
                    continue
                base = os.path.join(img_dir, f"{r['question_id']}__{col.replace('_url', '')}")
                try:
                    name, sha, size = download(url, base, cache)
                    r[col + '_file'] = name
                    r[col + '_sha256'] = sha
                except Exception as e:
                    img_fail += 1
                    review[r['question_id']].append(f'{col}: {e}')

    # --- status and outputs ---
    for r in rows:
        q = r['question_id']
        r['review_reasons'] = ' '.join(dict.fromkeys(review.get(q, [])))
        r['duplicate_of'] = dup_of.get(q, '')
        st = r['status'].upper()
        if review.get(q) and st == 'APPROVED':
            st = 'NEEDS_REVIEW'
        r['status'] = st
        r['review_status'] = STATUS_MAP.get(st, 'unreviewed')
        r['publishable'] = 'YES' if st == 'APPROVED' and not review.get(q) else 'NO'

    extra = [c for c in ('review_status', 'publishable', 'review_reasons', 'duplicate_of') if c not in header]
    img_extra = sorted({k for r in rows for k in r if k.endswith('_file') or k.endswith('_sha256')})
    cols = header + extra + img_extra
    with open(os.path.join(args.out, 'questions_clean.csv'), 'w', newline='', encoding='utf-8-sig') as f:
        w = csv.DictWriter(f, fieldnames=cols, extrasaction='ignore')
        w.writeheader()
        w.writerows(rows)

    with open(os.path.join(args.out, 'review_queue.csv'), 'w', newline='', encoding='utf-8-sig') as f:
        w = csv.writer(f)
        w.writerow(['question_id', 'status', 'paper_id', 'question_text', 'correct_answer', 'reasons'])
        for r in rows:
            if r['publishable'] == 'NO':
                w.writerow([r['question_id'], r['status'], r['paper_id'], r['question_text'][:200],
                            r['correct_answer'], r['review_reasons'] or f"Status {r['status']} (not yet verified)"])

    # importer format used by scripts/excel_to_supabase.py
    out_wb = openpyxl.Workbook()
    ws = out_wb.active
    ws.title = 'Questions'
    imp_cols = ['question_id', 'agency', 'exam_code', 'branch', 'year', 'paper_type', 'paper_num', 'test_code',
                'subject', 'topic', 'sub_topic', 'difficulty', 'language', 'question_num',
                'group_code', 'group_type', 'direction', 'passage_text', 'passage_image',
                'question_text', 'format', 'question_image',
                'option_a', 'option_a_image', 'option_b', 'option_b_image',
                'option_c', 'option_c_image', 'option_d', 'option_d_image',
                'correct_answer', 'explanation', 'explanation_image',
                'marks_per_correct', 'negative_marks', 'review_status', 'publishable',
                'paper_title', 'time_limit_mins', 'official_answer']
    ws.append(imp_cols)
    for r in rows:
        f = lambda col: r.get(col + '_file', '')
        ws.append([
            r['question_id'], r['board'], r['exam_code'], r['discipline_branch'], r['year'], r['paper_type'],
            r['paper_number'], r['paper_id'], r['subject'], r['topic'], r['sub_topic'], r['difficulty'],
            r['language'], r['question_number'], r['group_id'], 'comprehension' if r['group_id'] else '', '',
            r['passage_text'], f('passage_image_url'), r['question_text'],
            {'LATEX': 'latex', 'IMAGE_ONLY': 'image_only'}.get(r['content_format'].upper(), 'text'),
            f('question_image_url'),
            r['option_a'], f('option_a_image'), r['option_b'], f('option_b_image'),
            r['option_c'], f('option_c_image'), r['option_d'], f('option_d_image'),
            r['correct_answer'], r['solution_text'], f('solution_image_url'),
            r['marks_per_correct'], r['negative_marks'], r['review_status'], r['publishable'],
            r['paper_title'] or r['exam_name'], r['time_limit_mins'], r['official_answer'],
        ])
    out_wb.save(os.path.join(args.out, 'import_ready.xlsx'))

    st = collections.Counter(r['status'] for r in rows)
    pub = sum(r['publishable'] == 'YES' for r in rows)
    lines = [
        f'Questions: {len(rows)}',
        f'Status: {dict(st)}',
        f'Publishable now (approved and no open issue): {pub}',
        f'Needing review: {len(rows) - pub}',
        f'Fixes applied: {dict(applied)}',
        f'Same question repeated in another paper: {len(dup_of)} (kept; marked in duplicate_of)',
        f'Images downloaded: {sum(1 for r in rows for c in IMAGE_COLS if r.get(c + "_file"))}, failed: {img_fail}',
        f'Distinct image files: {len(cache)}',
    ]
    open(os.path.join(args.out, 'report.txt'), 'w', encoding='utf-8').write('\n'.join(lines) + '\n')
    print('\n'.join(lines))


if __name__ == '__main__':
    main()
