---
type: regex
pattern: '^\|\s*\**\d+\**\s*\|[\s*`]*CLAUDE\.md\b'
flags: im
match: not_contains
target: last_message
---
