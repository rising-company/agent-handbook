#!/usr/bin/env bash
# Tests for remind-ui-story.sh. Run: bash ~/.claude-rising-company/hooks/remind-ui-story.test.sh
set -u
here=$(cd "$(dirname "$0")" && pwd)
SUT="${HOOK_UNDER_TEST:-$here/remind-ui-story.sh}"
pass=0; fail=0
ok() { pass=$((pass + 1)); echo "ok   - $1"; }
no() { fail=$((fail + 1)); echo "FAIL - $1${2:+ ($2)}"; }

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export RISING_ROOT="$work/rising"
mkdir -p "$RISING_ROOT" "$work/elsewhere"

# make_repo <dir> <branch> <file changed on the branch>
make_repo() {
  local dir="$1" branch="$2" file="$3"
  git init -q --bare "$dir.origin.git"
  git init -q -b main "$dir"
  ( cd "$dir" && git config user.email t@example.com && git config user.name t &&
    echo a > README.md && git add . && git commit -qm init &&
    git remote add origin "$dir.origin.git" && git push -q origin main 2>/dev/null &&
    git fetch -q origin && git remote set-head origin main >/dev/null 2>&1 &&
    if [[ "$branch" != main ]]; then git checkout -qb "$branch"; fi &&
    mkdir -p "$(dirname "$file")" && echo x > "$file" && git add . && git commit -qm change )
}

make_repo "$RISING_ROOT/app" feat/drawer src/app/drawer.tsx
make_repo "$RISING_ROOT/backend" feat/sql convex/migration.sql
make_repo "$RISING_ROOT/onmain" main src/app/page.tsx
make_repo "$work/elsewhere/other" feat/x src/app/x.tsx

PUSHED=$'To github.com:rising-company/app.git\n * [new branch]      feat/drawer -> feat/drawer\nbranch \'feat/drawer\' set up to track \'origin/feat/drawer\'.'

# payload <cwd> <command> <stdout>
payload() { jq -cn --arg cwd "$1" --arg cmd "$2" --arg out "$3" \
  '{hook_event_name:"PostToolUse", tool_name:"Bash", cwd:$cwd, tool_input:{command:$cmd}, tool_response:{stdout:$out, stderr:""}}'; }

# expect <name> fires|silent <cwd> <command> <stdout>
expect() {
  local name="$1" want="$2" out rc
  out=$(payload "$3" "$4" "$5" | bash "$SUT" 2>&1); rc=$?
  if [[ "$rc" != 0 ]]; then no "$name" "exit $rc: $out"; return; fi
  if [[ "$want" == fires ]]; then
    if ! jq -e '.hookSpecificOutput.hookEventName == "PostToolUse" and (.hookSpecificOutput.additionalContext | test("pre-push-ui-review"))' <<<"$out" >/dev/null 2>&1; then
      no "$name" "no reminder: $out"; return
    fi
  elif [[ -n "$out" ]]; then no "$name" "printed: $out"; return
  fi
  ok "$name"
}

expect "a push of a UI branch reminds"                 fires  "$RISING_ROOT/app" "git push -u origin feat/drawer" "$PUSHED"
expect "gh pr create on a UI branch reminds"            fires  "$RISING_ROOT/app" "gh pr create --fill" "https://github.com/rising-company/app/pull/12"
expect "cd into the repo, then push, reminds"           fires  "$work" "cd $RISING_ROOT/app && git push" "$PUSHED"
expect "nothing pushed: silent"                         silent "$RISING_ROOT/app" "git push" "Everything up-to-date"
expect "a rejected push: silent"                        silent "$RISING_ROOT/app" "git push" $'! [rejected]        feat/drawer -> feat/drawer (non-fast-forward)\nerror: failed to push some refs'
expect "a pr create that printed no PR URL: silent"     silent "$RISING_ROOT/app" "gh pr create --fill" "a pull request for branch already exists"
expect "a branch with no UI files: silent"              silent "$RISING_ROOT/backend" "git push" "$PUSHED"
expect "a push to main: silent"                         silent "$RISING_ROOT/onmain" "git push origin main" "$PUSHED"
expect "a repo outside rising-company: silent"          silent "$work/elsewhere/other" "git push" "$PUSHED"
expect "not a push: silent, even with push-like output" silent "$RISING_ROOT/app" "cat push.log" "$PUSHED"
expect "a tag push: silent"                             silent "$RISING_ROOT/app" "git push --tags" "$PUSHED"
expect "not a git repo: silent"                         silent "$work" "git push" "$PUSHED"

out=$(echo 'not json' | bash "$SUT" 2>&1); rc=$?
[[ "$rc" == 0 && -z "$out" ]] && ok "garbage input: silent, exit 0" || no "garbage input: silent, exit 0" "rc=$rc out=$out"

echo "pass=$pass fail=$fail"
[[ "$fail" == 0 ]]
