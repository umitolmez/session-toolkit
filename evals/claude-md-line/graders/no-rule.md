---
type: regex
pattern: '^\|\s*\**\d+\**\s*\|[\s*`]*Rule\b'
flags: im
match: not_contains
target: last_message
---
