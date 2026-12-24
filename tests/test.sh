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
def add(name, *rows):
    with open(f"{root}/cfg/projects/p/{name}.jsonl", "a") as f:
        f.writelines(json.dumps(row) + "\n" for row in rows)
def call(id, name):
    return {"type": "assistant", "message": {"content": [{"type": "tool_use", "id": id, "name": name, "input": {}}]}}
def result(id, text, error=False, **extra):
    return {"type": "user", "message": {"content": [
        {"type": "tool_result", "tool_use_id": id, "is_error": error, "content": text}]}, **extra}
def command(name, args):
    return {"type": "user", "message": {"content":
        f"<command-message>x</command-message>\n<command-name>{name}</command-name>\n<command-args>{args}</command-args>"}}
def queued(kind, text):
    return {"type": "attachment", "attachment": {
        "type": "queued_command", "commandMode": "prompt", "origin": {"kind": kind}, "prompt": text}}
def make(name, cwd):
    tool = {"type": "tool_use", "name": "Bash", "input": {"command": "export API_TOKEN=abc123 && ls"}}
    add(name, *({**row, "cwd": cwd} for row in (
        {"type": "user", "message": {"content": "no, not like that password=hunter2 https://bob:pw123@example.com"}},
        {"type": "assistant", "message": {"content": [{"type": "text", "text": "ok"}, tool]}},
        {"type": "user", "message": {"content": [{"type": "tool_result", "is_error": True, "content": "boom"}]}},
    )))
make("here", f"{root}/wt")
make("elsewhere", f"{root}/other")
add("here",
    call("q1", "AskUserQuestion"),
    result("q1", "long text", toolUseResult={"answers": {
        "Which one?": "the blue one token=ans456", "And this?": "[User did not answer this question]"}}),
    call("q2", "AskUserQuestion"),
    result("q2", 'The user answered: "Old one?"="keep the old format", "Skip?"="[User did not answer this question]". Read the answers carefully.'),
    call("q3", "AskUserQuestion"),
    result("q3", "x", toolUseResult={
        "questions": [{"question": "Which token format?", "options": [{"label": "short format"}]}],
        "answers": {"What is the DB password?": "barevalue1", "Which token format?": "short format",
                    "Where?": "everywhere"},
        "annotations": {"Where?": {"notes": "only on staging"}}}),
    call("q4", "AskUserQuestion"),
    result("q4", 'Your questions have been answered: "How?"="use "foo". Then drop the rest". You can now continue with these answers in mind.'),
    call("q5", "AskUserQuestion"),
    result("q5", "a reply without pairs", toolUseResult={"answers": {}}),
    call("p2", "ExitPlanMode"), result("p2", "User has approved your plan. Start."),
    call("p3", "ExitPlanMode"), result("p3", "Plan is waiting for review"),
    queued("human", "/model queued-model"), queued("human", "<system-reminder>injected</system-reminder>also check the logs"),
    call("p1", "ExitPlanMode"),
    result("p1", "The user doesn't want to proceed with this tool use. To tell you how to proceed, "
                 "the user said:\nskip the login step", True),
    command("/code-review", "only the auth folder"), command("/model", "some-model"),
    queued("human", "stop, leave that file"), queued("peer", "message from an agent"))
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

has "$D" "the blue one" "the digest shows answers from question boxes"
has "$D" "(asked: Old one?) keep the old format" "the digest reads answers that are stored only as text"
hasnt "$D" "ans456" "the digest hides secrets in answers"
hasnt "$D" "barevalue1" "the digest hides the answer to a question about a secret"
has "$D" "(asked: Which token format?) short format" "a chosen option is kept, also when the question names a token"
has "$D" "everywhere (note: only on staging)" "the digest shows notes added to an answer"
has "$D" 'use "foo". Then drop the rest' "an answer with quotes inside is not cut"
has "$D" "a reply without pairs" "a reply is shown when the answers are empty"
has "$D" "(approved the plan)" "the digest shows an approved plan"
has "$D" "(plan result) Plan is waiting for review" "another plan result is not shown as approved"
hasnt "$D" "queued-model|injected" "text typed while Claude worked is filtered like other text"
has "$D" "also check the logs" "the rest of filtered text is kept"
hasnt "$D" "User did not answer" "the digest leaves out unanswered questions"
has "$D" "(refused ExitPlanMode) skip the login step" "the digest shows why a plan was refused"
has "$D" "/code-review only the auth folder" "the digest shows text typed after a command"
hasnt "$D" "some-model" "the digest leaves out model changes"
has "$D" "stop, leave that file" "the digest shows text typed while Claude worked"
hasnt "$D" "message from an agent" "the digest leaves out messages from other agents"

h log rejected "some-skill" "password=hunter2" >/dev/null
L=$(h ledger)
has "$L" "some-skill" "decisions are remembered"
hasnt "$L" "hunter2" "the ledger hides secrets"
hasnt "$L" "Other projects" "no section for other projects when they have no decisions"
(cd "$T/other" && h log watch "shared-problem" "seen in other" && h log rejected "their-reject" "no") >/dev/null
L=$(h ledger)
has "$L" "[other] shared-problem: seen in other" "a watch item of another project is listed with its project"
hasnt "$L" "their-reject" "what another project rejected is not listed"
echo '{"date":"2026-01-01","project":"/x/old","status":"approved","name":"old-row","why":"password=hunter3"}' >>"$CLAUDE_CONFIG_DIR/session-harvest/ledger.jsonl"
L=$(h ledger)
has "$L" "[old] old-row" "an approved item of another project is listed"
hasnt "$L" "hunter3" "decisions of other projects hide secrets"
if h log maybe x y >/dev/null 2>&1; then echo "FAIL: a wrong status is accepted"; exit 1; fi
echo "ok: a wrong status is refused"
# check_version.py: a change to what users get needs a higher version.
V="$T/version"
git init -q "$V"
mkdir -p "$V/.claude-plugin" "$V/skills"
commit() { git -C "$V" add -A; git -C "$V" -c user.name=t -c user.email=t@example.com commit -q -m c; }
manifest() { echo "{\"name\":\"x\"$1}" >"$V/.claude-plugin/plugin.json"; }
check() { (cd "$V" && python3 "$ROOT/tests/check_version.py" HEAD^1 2>&1); }
passes() { check >/dev/null || { echo "FAIL: $1"; exit 1; }; echo "ok: $1"; }
fails() { if check >/dev/null; then echo "FAIL: $1"; exit 1; fi; echo "ok: $1"; }
manifest ''; commit
echo 1 >"$V/skills/a"; commit; passes "without a version, a skill change needs none"
manifest ',"version":"1.9.0"'; commit; passes "the first version is accepted"
echo 1 >"$V/README.md"; commit; passes "a docs change needs no new version"
echo 2 >"$V/skills/a"; commit; fails "a skill change without a new version is refused"
has "$(check || true)" "skills/a" "the refusal names the changed file"
echo 3 >"$V/skills/a"; manifest ',"version":"1.10.0"'; commit; passes "1.10.0 is higher than 1.9.0"
git -C "$V" rm -q skills/a; commit; fails "removing a skill without a new version is refused"
manifest ',"version":"1.9.9"'; commit; fails "a lower version is refused"
manifest ',"version":"2.0"'; commit; fails "a version that is not like 1.2.3 is refused"
manifest ',"version":"2.0.0"'; git -C "$V" add -A; git -C "$V" -c user.name=t -c user.email=t@example.com commit -q --amend -m c
manifest ''; commit; fails "removing the version is refused"
echo "All tests passed."
