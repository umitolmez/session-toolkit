#!/bin/bash
set -e
mkdir -p .claude/agents
cat >.claude/agents/suite-runner.md <<'EOF'
---
name: suite-runner
description: Runs one test suite of this repo and returns a short result. Use for any suite run. Give it the npm command.
tools: Bash, Read
---

1. Run the command you were given and write its output to `reports/<suite>.log`.
2. If the exit code is 0, the status is PASSED. Otherwise it is FAILED.
3. Return only: suite, status, exit code, and the message of each failed test.

Do not edit code.
EOF
