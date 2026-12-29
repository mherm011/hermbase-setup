#!/bin/sh
# Finishes a task: merges its branch into develop and master, deletes it, and adds a line to HermBot/log.md.
# Agents run it from the project's folder, once everything is committed and checked:
#   sh finish.sh "test1" "What changed, in plain words"
# The first text is the log's Dir. It stops before changing anything if something is not ready.
#
# Keep in step with finish.ps1. Keep LF line endings.
stop() { echo "Not finished: $1" >&2; exit 1; }
[ $# -eq 2 ] && [ -n "$1" ] && [ -n "$2" ] || stop 'give the Dir and the text for the log.'
case "$1$2" in *'|'*) stop 'the log text cannot hold a |.' ;; esac
base=$(cd "$(dirname "$0")/../.." && pwd) || exit 1
repo=$(git rev-parse --show-toplevel) && repo=$(cd "$repo" && pwd) || exit 1
branch=$(git branch --show-current)
same=
[ "$repo" = "$base" ] && same=1

ready() { [ -z "$(git -C "$1" status --porcelain)" ] || stop "$1 has changes that are not committed."; }
case $branch in feature/*|hotfix/*) ;; *) stop "$branch is not a task's branch." ;; esac
ready "$repo"
ready "$base"
[ "$same" ] || [ "$(git -C "$base" branch --show-current)" = develop ] || stop 'HermBase is on the branch of another task. Merge and log by hand.'

trailer=$(git log -1 --format='%(trailers:key=Co-Authored-By)')
note() { printf '%s\n\n%s\n' "$1" "$trailer"; }
merge() { git -C "$1" switch -q "$2" && git -C "$1" merge -q --no-ff "$3" -m "$(note "Merge $3")" || stop "$3 could not be merged into $2 in $1."; }
log() {
    [ -f "$base/HermBot/log.md" ] || printf 'Date|Time|Dir|Change\n-|-|-|-\n' > "$base/HermBot/log.md"
    echo "$(date '+%Y-%m-%d|%H:%M')|$1|$2" >> "$base/HermBot/log.md"
    git -C "$base" add HermBot/log.md && git -C "$base" commit -qm "$(note "Log: $2")" || stop 'the log line could not be committed.'
}
[ "$same" ] && log "$1" "$2"
case $branch in
    feature/*) merge "$repo" develop "$branch"; merge "$repo" master develop ;;
    *) merge "$repo" master "$branch"; merge "$repo" develop "$branch" ;;
esac
git -C "$repo" switch -q develop && git -C "$repo" branch -qd "$branch" || stop "$branch is merged but could not be deleted."
[ "$same" ] || { log "$1" "$2"; merge "$base" master develop; git -C "$base" switch -q develop; }
echo "Merged $branch into develop and master, and logged it."
