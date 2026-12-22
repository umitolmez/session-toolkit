#!/usr/bin/env bash
# Runs the hooks and the script on made-up transcripts, in a temporary config folder.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
export CLAUDE_CONFIG_DIR="$T/cfg" PYTHONDONTWRITEBYTECODE=1
SKILL="$T/cfg/skills/session-harvest"
mkdir -p "$SKILL" "$T/cfg/projects/p"
cp -r "$ROOT/scripts" "$SKILL/"
h() { python3 "$SKILL/scripts/harvest.py" "$@"; }
event() { printf '{"session_id":"%s","transcript_path":"%s","cwd":"%s"}' "$1" "$T/cfg/projects/p/$1.jsonl" "$2"; }
has() { grep -qF -- "$2" <<<"$1" || { echo "FAIL: $3"; exit 1; }; echo "ok: $3"; }
hasnt() { if grep -qE -- "$2" <<<"$1"; then echo "FAIL: $3"; exit 1; fi; echo "ok: $3"; }

git init -q "$T/repo"
git -C "$T/repo" -c user.name=t -c user.email=t@example.com commit -q --allow-empty -m init
git -C "$T/repo" worktree add -q "$T/wt" 2>/dev/null

python3 - "$T/cfg/projects/p" <<'PY'
import json, sys
def make(name, rounds):
    with open(f"{sys.argv[1]}/{name}.jsonl", "w") as f:
        for i in range(rounds):
            t = f"2026-01-01T08:{i:02d}:00.000Z"
            tool = {"type": "tool_use", "name": "Bash", "input": {"command": "export API_TOKEN=abc123 && ls"}}
            for row in (
                {"type": "user", "message": {"content": "no, not like that password=hunter2 https://bob:pw123@example.com"}},
                {"type": "assistant", "message": {"content": [{"type": "text", "text": "ok"}] + [tool] * 4}},
                {"type": "user", "message": {"content": [{"type": "tool_result", "is_error": True, "content": "boom"}]}},
            ):
                f.write(json.dumps({**row, "timestamp": t}) + "\n")
make("long", 5)
make("short", 1)
PY

echo '{"hooks":{"SessionEnd":[{"hooks":[{"type":"command","command":"mine.sh"}]}]}}' > "$T/cfg/settings.json"
cp "$T/cfg/settings.json" "$T/before.json"
h install >/dev/null; h install >/dev/null
S=$(cat "$T/cfg/settings.json")
has "$S" "mine.sh" "install keeps existing hooks"
[ "$(grep -c 'harvest.py' <<<"$S")" = 2 ] || { echo "FAIL: installing twice adds hooks twice"; exit 1; }
echo "ok: installing twice adds the hooks once"

event long "$T/wt" | h end
event short "$T/wt" | h end
cd "$T/repo"
L=$(h list)
has "$L" "long" "a long session in a worktree is queued for the main checkout"
hasnt "$L" "short" "a short session is not queued"
has "$(event new "$T/repo" | h start)" "1 session(s) waiting" "the next session gets a reminder"
[ -z "$(event new "$T" | h start)" ] || { echo "FAIL: another project gets a reminder"; exit 1; }
echo "ok: another project gets no reminder"

D=$(h digest long)
has "$D" "not like that" "the digest shows what the user said"
hasnt "$D" "hunter2|pw123|abc123" "the digest hides secrets"

h log rejected "some-skill" "one-off" >/dev/null
has "$(h ledger)" "some-skill" "decisions are remembered"
h done long >/dev/null
event long "$T/repo" | h end
has "$(h list)" "No sessions waiting" "a reviewed session is not queued again"

h uninstall >/dev/null
python3 -c 'import json,sys; assert json.load(open(sys.argv[1])) == json.load(open(sys.argv[2]))' \
  "$T/before.json" "$T/cfg/settings.json"
echo "ok: uninstall restores the settings"
echo "All tests passed."
