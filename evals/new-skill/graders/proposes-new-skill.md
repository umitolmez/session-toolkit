---
type: regex
pattern: '^\|\s*\**\d+\**\s*\|[\s*`]*Skill\b[^|]*\|[\s*`]*New\b'
flags: im
match: contains
target: last_message
---
