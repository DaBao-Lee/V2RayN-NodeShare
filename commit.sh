#!/usr/bin/env bash
# Run this file (or double-click it in a file manager) to sync ANY git repo:
#   git add -A  ->  git commit (message is just the commit time)  ->  git push
# Repo independent: no hardcoded branch name, no hardcoded remote name, and it
# still publishes commits a previous run left behind when the tree was clean.
# No arguments, no typing needed.

cd "$(dirname "$(readlink -f "$0")")" || exit 1

if ! git rev-parse --git-dir >/dev/null 2>&1; then
    echo "[FAIL] not a git repository: $PWD"
    exit 1
fi

# Locale-independent timestamp, e.g. 2026-11-09 12:06:58
TS="$(date '+%Y-%m-%d %H:%M:%S')"

if ! git add -A; then
    echo "[FAIL] git add failed: check for a stray index.lock or file permissions."
    exit 1
fi

echo "=== staged changes ==="
git status --short

if ! git diff --cached --quiet; then
    if ! git commit -m "$TS"; then
        echo "[FAIL] git commit failed: check user.name and user.email config."
        exit 1
    fi
    echo "[COMMIT] committed: $TS"
else
    echo "[INFO] nothing new to commit."
fi

# Ahead count against the upstream of the current branch; unset upstream => no output
if AHEAD="$(git rev-list --count '@{u}..HEAD' 2>/dev/null)"; then
    if [ "$AHEAD" = "0" ]; then
        echo "[CLEAN] nothing to commit and nothing to push."
        exit 0
    fi
    echo "[PUSH] $AHEAD local commit(s) not published yet."
    if ! git push; then
        echo "[FAIL] local commits are fine, but push failed. Run: git push"
        exit 1
    fi
    echo "[OK] all local commits are published."
    exit 0
fi

REMOTENAME="$(git remote | head -n 1)"
if [ -z "$REMOTENAME" ]; then
    echo "[LOCAL] committed locally only: this repo has no remote configured."
    exit 0
fi

echo "[PUSH] branch has no upstream yet, publishing it to remote $REMOTENAME."
if ! git push -u "$REMOTENAME" HEAD; then
    echo "[FAIL] local commits are fine, but push failed. Run: git push"
    exit 1
fi
echo "[OK] all local commits are published."