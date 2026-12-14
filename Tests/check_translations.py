"""Verify coverage of the Chinese source text, design catalog and format placeholders."""
import json
import re
from pathlib import Path

root = Path(__file__).resolve().parents[1]
en = json.loads((root / 'Localization/en.json').read_bytes())
phrases = set(json.loads((root / 'Artwork/RoleNotes.json').read_bytes()).values())
for folder, suffix in (('Sources', 'swift'), ('Windows', 'cs')):
    for source in (root / folder).glob('*.' + suffix):
        phrases.update(re.findall(r'"([^"\n]*[\u4e00-\u9fff][^"\n]*)"', source.read_text(encoding='utf-8')))
for choice in json.loads((root / 'Artwork/Choices.json').read_bytes()):
    phrases.update(choice[k] for k in ('group', 'title', 'note'))
# Language names stay in their native scripts so users can always switch back.
phrases -= {'简体中文', '简体中文  ▾', 'Language · 简体中文 / English'}
assert phrases == set(en), (sorted(phrases - set(en)), sorted(set(en) - phrases))
for key, value in en.items():
    assert value.strip() and not re.search(r'[\u4e00-\u9fff]', value), (key, value)
    assert sorted(re.findall(r'\{\d+\}', key)) == sorted(re.findall(r'\{\d+\}', value)), key
print(f'Checked {len(en)} English translations and their placeholders across macOS and Windows.')
