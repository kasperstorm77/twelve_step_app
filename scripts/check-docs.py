#!/usr/bin/env python3
"""Check the documents, the history and the memory notes.

Run: python3 scripts/check-docs.py

- Every relative link in a Markdown file leads to a file, and its #anchor to a heading.
- Documents that say what is built (docs/quick_start.md D1) hold no dates.
- Each history file has "## Rules" (#### headings, "- DO: ", "- DO NOT: ") and then
  "## Done, newest first" ("date | id | what | commits or -"), newest on top, at most 600 characters a line.
- The plan's index and its task blocks name the same ids.
- Each memory note has a name, a description and a type, and one line in MEMORY.md.

Prints one line per fault; exit 1 when there is any.
"""
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PRIVATE = 'NEVER_READ_THIS_FILE.md'
UNDATED = ['AGENTS.md', 'README.md', 'docs/architecture.md', 'docs/deployment.md', 'docs/quick_start.md',
           'docs/technical_research.md', 'docs/play_store-retain/PLAY_STORE_DESCRIPTIONS.md']
UNDATED_GLOBS = ['lib/*/AGENTS.md', '.agents/skills/*/SKILL.md', '.claude/agents/*.md', 'docs/research/*.md']
DATE = re.compile(r'\b20\d\d-\d\d(-\d\d)?\b')
faults = []


def fault(path, line, text):
    faults.append(f'{path.relative_to(ROOT)}:{line}: {text}')


def read(path):
    return path.read_text(encoding='utf-8')


def without_code(text):
    """The text with fenced blocks blanked, line numbers kept."""
    return re.sub(r'^```.*?^```', lambda m: '\n' * m.group(0).count('\n'), text, flags=re.S | re.M)


def anchors(text):
    found = set()
    for title in re.findall(r'^#+ (.+)$', without_code(text), re.M):
        title = re.sub(r'\[([^\]]*)\]\([^)]*\)', r'\1', title).strip().lower()
        found.add(re.sub(r'[^\w\- ]', '', title).replace(' ', '-'))
    return found


def check_links():
    listed = subprocess.run(['git', 'ls-files', '-co', '--exclude-standard', '*.md'],
                            cwd=ROOT, capture_output=True, text=True, check=True).stdout.split('\n')
    for name in listed:
        path = ROOT / name
        if not name or path.name == PRIVATE or path.is_symlink() or not path.is_file():
            continue
        for n, line in enumerate(without_code(read(path)).split('\n'), 1):
            for target in re.findall(r'\]\(([^)\s]+)\)', line):
                if re.match(r'[a-z]+:', target):
                    continue
                file, _, anchor = target.partition('#')
                to = (path.parent / file).resolve() if file else path
                if not to.exists():
                    fault(path, n, f'no such file: {target}')
                elif anchor and to.suffix == '.md' and anchor not in anchors(read(to)):
                    fault(path, n, f'no such heading: {target}')


def check_dates():
    paths = [ROOT / p for p in UNDATED] + [p for g in UNDATED_GLOBS for p in ROOT.glob(g)]
    for path in paths:
        for n, line in enumerate(read(path).split('\n'), 1):
            if DATE.search(line):
                fault(path, n, 'a date in a document that says what is built')


def check_history():
    for path in sorted((ROOT / 'docs/history').glob('*.md')):
        if path.name == 'README.md':
            continue
        part, last = None, '9999'
        for n, line in enumerate(read(path).split('\n'), 1):
            if len(line) > 600:
                fault(path, n, f'{len(line)} characters, the limit is 600')
            if not line.strip() or line.startswith('# '):
                continue
            if line.startswith('## '):
                part = line[3:]
                if part not in ('Rules', 'Done, newest first'):
                    fault(path, n, f'unknown part "{part}"')
            elif part == 'Rules':
                if not line.startswith(('#### ', '- DO: ', '- DO NOT: ')):
                    fault(path, n, 'a rule line is "- DO: …", "- DO NOT: …" or a "#### " heading')
            elif part == 'Done, newest first':
                fields = line.split(' | ')
                if len(fields) != 4 or not re.fullmatch(r'\d{4}-\d\d-\d\d', fields[0]):
                    fault(path, n, 'a done line is "date | id | what | commits or -"')
                elif fields[0] > last:
                    fault(path, n, 'newer than the line above it')
                else:
                    last = fields[0]
            else:
                fault(path, n, 'a line before "## Rules"')


def check_plan():
    path = ROOT / 'docs/implementation_plan.md'
    text = read(path)
    index = re.findall(r'^\| \[([a-z0-9-]+)\]\(#', text, re.M)
    blocks = re.findall(r'^### ([a-z0-9-]+)$', text, re.M)
    if index != blocks:
        fault(path, 1, f'index and tasks differ: {sorted(set(index) ^ set(blocks)) or "in order"}')
    for block in re.split(r'^### ', text, flags=re.M)[1:]:
        for part in ('**What:**', '**Why:**', '**Done when:**', '**State:**', '**Next:**'):
            if part not in block:
                fault(path, 1, f'{block.split()[0]} has no {part}')


def check_memory():
    folder = ROOT / 'memory'
    index = read(folder / 'MEMORY.md')
    listed = re.findall(r'^- \[[^\]]+\]\(([^)]+)\.md\)', index, re.M)
    notes = {p.stem: p for p in folder.glob('*.md') if p.name != 'MEMORY.md'}
    if sorted(listed) != sorted(notes):
        fault(folder / 'MEMORY.md', 1, f'lists other notes than the folder holds: {sorted(set(listed) ^ set(notes))}')
    for stem, path in notes.items():
        text = read(path)
        for pattern, what in ((rf'\A---\nname: {re.escape(stem)}\n', 'name'), (r'^description: \S', 'description'),
                              (r'^  type: (user|feedback|project|reference)$', 'type')):
            if not re.search(pattern, text, re.M):
                fault(path, 1, f'no valid {what}')
        for link in re.findall(r'\[\[([^\]]+)\]\]', text):
            if link not in notes:
                fault(path, 1, f'[[{link}]] names no note')


for check in (check_links, check_dates, check_history, check_plan, check_memory):
    check()
print('\n'.join(faults) if faults else 'documents, history, plan and memory are in order')
sys.exit(1 if faults else 0)
