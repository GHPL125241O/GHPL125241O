#!/usr/bin/env bash
# publish.sh: push this folder to GitHub, hidden folders (like .github/workflows) included.
#
# Why this exists: dragging files into the GitHub website silently skips hidden folders such as
# `.github`, which is where the workflows live. This script uses git, which never skips them.
#
# It is safe to run on a repo that already has content: it only ADDS files that are missing from
# the repo. It never overwrites or deletes anything that is already there.
#
# Usage:   bash publish.sh                    add only the files the repo is missing
#          OVERWRITE=1 bash publish.sh       also replace files that already exist with the ones
#                                            in this folder (data/ is never touched, so your
#                                            logged modules and CTFs are safe)
# Needs:   git, and a way to push (personal access token over HTTPS, or an SSH key).
# Option:  REPO_URL=git@github.com:OWNER/REPO.git bash publish.sh     (use SSH instead)
set -euo pipefail

REPO_URL="${REPO_URL:-https://github.com/GHPL125241O/GHPL125241O.git}"
BRANCH="${BRANCH:-main}"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

echo "==> Target: $REPO_URL (branch $BRANCH)"
echo "==> Fetching the repo (it must already exist on GitHub, it can be empty)..."
if ! git clone --quiet "$REPO_URL" "$work/repo" 2>"$work/clone.err"; then
  cat "$work/clone.err" >&2
  echo "Could not clone. Check the repo exists, the name is spelled exactly right, and you are signed in." >&2
  exit 1
fi
cd "$work/repo"
git checkout -q -B "$BRANCH"

# Use a throwaway identity only if you have none configured.
if ! git config --get user.email >/dev/null; then
  git config user.name "GHPL125241O"
  git config user.email "GHPL125241O@users.noreply.github.com"
fi

if [ "${OVERWRITE:-0}" = "1" ]; then
  echo "==> OVERWRITE=1: replacing existing files with the ones from this folder (data/ is never touched)..."
  tar -C "$here" --exclude=./publish.sh --exclude=./.git --exclude='__pycache__' --exclude=./data -cf - . \
    | tar -C "$work/repo" -xf -
else
  echo "==> Copying files that are missing from the repo (hidden folders included)..."
  tar -C "$here" --exclude=./publish.sh --exclude=./.git --exclude='__pycache__' -cf - . \
    | tar -C "$work/repo" --skip-old-files -xf -
fi

git add -A
if git diff --cached --quiet; then
  echo "==> Nothing to add: the repo already has every file."
  exit 0
fi

echo "==> Adding these files:"
git diff --cached --name-status | sed 's/^/    /'
git commit -q -m "Add workflows and fix username spelling"
echo "==> Pushing (a password prompt wants a personal access token, not your GitHub password)..."
git push -u origin "$BRANCH"
echo
echo "Done. Next: Settings > Pages > Source: GitHub Actions, then Actions > Deploy Website > Run workflow, then Update Graveyard Stats > Run workflow."
