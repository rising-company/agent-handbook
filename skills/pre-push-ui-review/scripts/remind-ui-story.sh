#!/usr/bin/env bash
# PostToolUse hook (matcher: Bash). After a push or `gh pr create` LANDS on a
# Rising Company branch whose diff touches UI files, it reminds the agent to run
# the `pre-push-ui-review` skill: the visual-story comment, every frame on the
# PR's Capture story, and the story URL in the report (handbook ADR-0015).
#
# It REMINDS; it never blocks. A false negative is "no reminder" (the status
# quo) and a false positive is one line of context, so it fails SILENT on
# anything it cannot read plainly and always exits 0.
#
# It decides in two stages: the command says whether this might be a push or a
# PR, and the tool OUTPUT says whether one landed. Then the repo must be under
# $RISING_ROOT (default ~/rising-company), off main/master, with UI files in its
# diff against origin's default branch.
#
# Tests: remind-ui-story.test.sh
set -u
trap 'exit 0' ERR

ROOT="${RISING_ROOT:-$HOME/rising-company}"
input=$(cat) || exit 0
command -v jq >/dev/null 2>&1 || exit 0
cmd=$(jq -r '.tool_input.command // empty' <<<"$input" 2>/dev/null) || exit 0
cwd=$(jq -r '.cwd // empty' <<<"$input" 2>/dev/null) || exit 0
out=$(jq -r '[.tool_response.stdout // "", .tool_response.stderr // "", (.tool_response | strings)] | join("\n")' <<<"$input" 2>/dev/null) || exit 0
[[ -n "$cmd" ]] || exit 0

# Stage 1: the command, and the output as evidence it landed.
kind=""
if [[ "$cmd" =~ (^|[[:space:]\;\&\|\(])git[[:space:]]+push([[:space:]]|$) ]]; then
  [[ "$cmd" =~ --tags|--delete|[[:space:]]-d([[:space:]]|$) ]] && exit 0
  [[ "$out" == *"Everything up-to-date"* || "$out" == *"[rejected]"* || "$out" == *"failed to push"* || "$out" == *"fatal:"* ]] && exit 0
  [[ "$out" =~ -\>[[:space:]] ]] || exit 0
  kind=push
elif [[ "$cmd" =~ (^|[[:space:]\;\&\|\(])gh[[:space:]]+pr[[:space:]]+create([[:space:]]|$) ]]; then
  [[ "$out" =~ https://github\.com/[^[:space:]]+/pull/[0-9]+ ]] || exit 0
  kind=pr
else
  exit 0
fi

# A leading `cd <literal path> &&` moves the repo the command ran in.
if [[ "$cmd" =~ ^[[:space:]]*cd[[:space:]]+([^[:space:]\;\&\|]+)[[:space:]]*\&\& ]]; then
  target="${BASH_REMATCH[1]}"
  target="${target/#\~/$HOME}"
  [[ "$target" == /* ]] || target="$cwd/$target"
  cwd="$target"
fi
[[ -n "$cwd" && -d "$cwd" ]] || exit 0

# Stage 2: a Rising repo, off the trunk, with UI files changed.
top=$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null) || exit 0
root=$(cd "$ROOT" 2>/dev/null && pwd -P) || exit 0
top=$(cd "$top" && pwd -P)
[[ "$top/" == "$root/"* ]] || exit 0
branch=$(git -C "$top" branch --show-current 2>/dev/null) || exit 0
[[ -n "$branch" && "$branch" != main && "$branch" != master ]] || exit 0

base=$(git -C "$top" symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null || echo origin/main)
git -C "$top" rev-parse -q --verify "$base" >/dev/null 2>&1 || exit 0
files=$(git -C "$top" diff --name-only "$base...HEAD" 2>/dev/null) || exit 0
ui=$(grep -E '\.(tsx|jsx|css|scss|sass|less|html|vue|svelte|astro|mdx|svg)$|(^|/)(app|components|pages|styles|public)/' <<<"$files" |
  grep -Ev '(^|/)(tests?|e2e|__tests__)/|\.(test|spec)\.' | head -3 || true)
[[ -n "$ui" ]] || exit 0

repo=$(basename "$top")
what=push; [[ "$kind" == pr ]] && what=PR
msg="This $what is on a Rising UI branch ($repo, $branch; e.g. $(tr '\n' ' ' <<<"$ui" | sed 's/ *$//')). "
msg+="Unless this branch's visual story is already posted and nothing visible changed since: run the pre-push-ui-review skill now. "
msg+="Post the before/after comment (story link first, checked by check-visual-story.sh), keep every frame on the PR's Capture story "
msg+="(capture story ensure / add), then capture story status done and capture story pr <number>. "
msg+="Put the story URL (capture story url) beside the PR link in your report. If nothing renders differently, say so in one line of the PR description instead."
jq -cn --arg m "$msg" '{hookSpecificOutput: {hookEventName: "PostToolUse", additionalContext: $m}}'
exit 0
