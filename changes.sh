#!/bin/sh
# Lists file changes that are not committed yet, in HermBase and every project, with the time each was made.
# Changes nothing. Agents run it when a session starts, to log the person's own changes.
#
# Prints: date|time|folder|branch|change|file. A ~ before the time means about: a deleted file has no time
# of its own, so its folder's is used. "no repo" means a project without a repository.
#
# Keep in step with changes.ps1. Keep LF line endings.
root=$(cd "$(dirname "$0")/../.." && pwd) || exit 1

time_of() {
    path=$1 about=
    while [ ! -e "$path" ] && [ ! -L "$path" ]; do path=$(dirname "$path") about='~'; done
    date -r "$path" "+%Y-%m-%d|$about%H:%M"
}

show_changes() {
    branch=$(git -C "$1" branch --show-current)
    git -C "$1" --no-optional-locks -c core.quotepath=off status --porcelain --no-renames --untracked-files=all |
    while IFS= read -r line; do
        file=${line#???} file=${file#\"} file=${file%\"}
        case $line in '??'*) kind=new ;; D*|?D*) kind=deleted ;; *) kind=edited ;; esac
        echo "$(time_of "$1/$file")|$2|$branch|$kind|$file"
    done
}

show_project() {
    [ -d "$1" ] || return
    name=${1#"$root/Public/projects/"} name=${name%/}
    if [ -e "$1/.git" ]; then show_changes "${1%/}" "$name"
    else echo "$(time_of "$1")|$name||no repo|"; fi
}

show_changes "$root" HermBase
for folder in "$root"/Public/projects/*/; do
    # Folders that HermBase's repository leaves out are projects. The others group projects.
    if git -C "$root" check-ignore -q "${folder#"$root/"}"; then show_project "$folder"
    else for project in "$folder"*/; do show_project "$project"; done; fi
done
exit 0
