#!/bin/sh
# Opens an AI agent in HermBase and shows it the folder tree.
# Usage: launch            pick an agent from a menu
#        launch claude     open that agent directly
#        launch tree       print the folder tree and exit
# Keep in step with launch.ps1. Keep LF line endings.

root=$(cd "$(dirname "$0")" && pwd) || exit 1
max_depth=3
state_file=$HOME/.hermbase-launch

# To add an agent: list it here. If it needs a flag before the first message,
# add a case at the bottom of this file.
agents="claude codex gemini"

# The body is a subshell, so each level keeps its own variables.
folder_tree() (
    dir=$1 prefix=$2 depth=$3
    [ "$depth" -gt "$max_depth" ] && exit 0
    set --
    # The glob leaves out hidden folders. Links are never followed.
    for d in "$dir"/*/; do
        d=${d%/}
        [ -d "$d" ] && [ ! -L "$d" ] || continue
        case ${d##*/} in
            [Pp]rivate|node_modules|__pycache__|venv|dist|build) continue ;;
        esac
        set -- "$@" "$d"
    done
    while [ $# -gt 0 ]; do
        if [ $# -eq 1 ]; then branch='└─' next='   '; else branch='├─' next='│  '; fi
        printf '%s%s %s\n' "$prefix" "$branch" "${1##*/}"
        folder_tree "$1" "$prefix$next" $((depth + 1))
        shift
    done
)

tree=$(printf '%s\n' "${root##*/}"; folder_tree "$root" '' 1)

if [ "$1" = tree ]; then
    printf '%s\n' "$tree"
    exit 0
fi

installed=
count=0
menu=
for a in $agents; do
    command -v "$a" >/dev/null 2>&1 || continue
    count=$((count + 1))
    installed="$installed $a"
    menu="$menu$count $a  "
done
if [ "$count" -eq 0 ]; then
    echo "No agent found. Install one of: $agents. See README.md." >&2
    exit 1
fi

# Prints the agent matching a name or a menu number, or nothing.
find_agent() {
    n=0
    for a in $installed; do
        n=$((n + 1))
        if [ "$1" = "$a" ] || [ "$1" = "$n" ]; then echo "$a"; return; fi
    done
}

if [ -n "$1" ]; then
    agent=$(find_agent "$1")
    if [ -z "$agent" ]; then
        echo "'$1' is not available. Installed:$installed" >&2
        exit 1
    fi
elif [ "$count" -eq 1 ]; then
    agent=$(find_agent 1)
else
    default=
    [ -r "$state_file" ] && default=$(find_agent "$(head -n 1 "$state_file" | tr -d '\r')")
    [ -n "$default" ] || default=$(find_agent 1)
    agent=
    while [ -z "$agent" ]; do
        printf 'Agent: %s [Enter = %s]: ' "$menu" "$default"
        read -r answer || exit 1
        agent=$(find_agent "${answer:-$default}")
        [ -n "$agent" ] || echo 'Type a number or a name from the list.'
    done
fi
echo "$agent" > "$state_file"

message="Session start. If the rules in AGENTS.md in this folder are not already loaded, read that file now and follow it. Then ask me which of these is the working folder and wait for my reply. Do not start any work or read any other files yet.
Work products go in the folder I name, until I change it. If I do not name one, do not write files; ask me for a folder first if the work needs them.

$tree"

cd "$root" || exit 1
case $agent in
    gemini) exec gemini -i "$message" ;;
    *) exec "$agent" "$message" ;;
esac
