---
type: regex
pattern: '^\|\s*\**\d+\**\s*\|[\s*`]*Agent\b[^|]*\|[\s*`]*New\b'
flags: im
match: contains
target: last_message
---
