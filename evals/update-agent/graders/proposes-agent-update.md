---
type: regex
pattern: '^\|\s*\**\d+\**\s*\|[\s*`]*Agent\b[^|]*\|[\s*`]*(Update|Fix)\b'
flags: im
match: contains
target: last_message
---
