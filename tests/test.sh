#!/usr/bin/env bash
# Runs the script on made-up transcripts, in a temporary config folder.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
export CLAUDE_CONFIG_DIR="$T/cfg" PYTHONDONTWRITEBYTECODE=1
mkdir -p "$T/cfg/projects/p" "$T/other"
h() { python3 "$ROOT/skills/harvest/scripts/harvest.py" "$@"; }
has() { grep -qF -- "$2" <<<"$1" || { echo "FAIL: $3"; exit 1; }; echo "ok: $3"; }
hasnt() { if grep -qE -- "$2" <<<"$1"; then echo "FAIL: $3"; exit 1; fi; echo "ok: $3"; }

git init -q "$T/repo"
git -C "$T/repo" -c user.name=t -c user.email=t@example.com commit -q --allow-empty -m init
git -C "$T/repo" worktree add -q "$T/wt" 2>/dev/null

python3 - "$T" <<'PY'
import json, sys
root = sys.argv[1]
def make(name, cwd):
    with open(f"{root}/cfg/projects/p/{name}.jsonl", "w") as f:
        tool = {"type": "tool_use", "name": "Bash", "input": {"command": "export API_TOKEN=abc123 && ls"}}
        for row in (
            {"type": "user", "message": {"content": "no, not like that password=hunter2 https://bob:pw123@example.com"}},
            {"type": "assistant", "message": {"content": [{"type": "text", "text": "ok"}, tool]}},
            {"type": "user", "message": {"content": [{"type": "tool_result", "is_error": True, "content": "boom"}]}},
        ):
            f.write(json.dumps({**row, "cwd": cwd}) + "\n")
make("here", f"{root}/wt")
make("elsewhere", f"{root}/other")
PY

cd "$T/repo"
R=$(h recent)
has "$R" "here" "a session from a worktree is listed for the main checkout"
hasnt "$R" "elsewhere" "a session of another project is not listed"
hasnt "$R" "hunter2|pw123" "the list hides secrets"

hasnt "$R" "\[reviewed" "a new session is not marked as reviewed"
h reviewed here >/dev/null
R=$(h recent)
has "$R" "[reviewed" "a reviewed session is marked"
hasnt "$R" "new prompts since" "a reviewed session without new prompts says so"
echo '{"type":"user","message":{"content":"one more thing"}}' >>"$T/cfg/projects/p/here.jsonl"
has "$(h recent)" "1 new prompt since" "a new prompt after a review is counted"

N=$(h digest here | sed -n 's/^Read up to entry \([0-9]*\)\.$/\1/p')
echo '{"type":"user","message":{"content":"typed during the review"}}' >>"$T/cfg/projects/p/here.jsonl"
h reviewed here "$N" >/dev/null
has "$(h recent)" "1 new prompt since" "a prompt typed after the digest is not marked as reviewed"
if h reviewed here abc >/dev/null 2>&1; then echo "FAIL: a wrong entry number is accepted"; exit 1; fi
echo "ok: a wrong entry number is refused"

h reviewed here >/dev/null
for i in $(seq 1 11); do
  sed 's/not like that/session '"$i"' /' "$T/cfg/projects/p/here.jsonl" >"$T/cfg/projects/p/extra$i.jsonl"
  touch -t "2020010100$(printf %02d "$i")" "$T/cfg/projects/p/extra$i.jsonl"
done
for i in $(seq 2 11); do h reviewed "extra$i" >/dev/null; done
has "$(h recent)" "extra1 " "reviewed sessions do not push an unreviewed one off the list"
rm "$T"/cfg/projects/p/extra*.jsonl
has "$(h ledger)" "No earlier decisions." "reviewed sessions are not listed as decisions"

D=$(h digest here)
has "$D" "not like that" "the digest shows what the user said"
has "$D" "boom" "the digest shows errors"
hasnt "$D" "hunter2|pw123|abc123" "the digest hides secrets"

h log rejected "some-skill" "password=hunter2" >/dev/null
L=$(h ledger)
has "$L" "some-skill" "decisions are remembered"
hasnt "$L" "hunter2" "the ledger hides secrets"
if h log maybe x y >/dev/null 2>&1; then echo "FAIL: a wrong status is accepted"; exit 1; fi
echo "ok: a wrong status is refused"
echo "All tests passed."
