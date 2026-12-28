#!/bin/sh
# Sets up HermBase on a Mac or Linux machine: agents, their settings, and the launch command.
# Safe to run again. It never overwrites a HermBase file or an existing settings file.
#
# From the HermBase folder:  sh setup.sh [claude] [codex] [gemini]
# From the web:              curl -fsSL https://raw.githubusercontent.com/mherm011/hermbase-setup/main/setup.sh | sh
#
# Optional environment variables:
#   HERMBASE_AGENTS     agents to set up, such as "claude codex" (skips the question)
#   HERMBASE_DIR        where HermBase goes (default: ~/Documents/HermBase)
#   HERMBASE_ARCHIVE    address of the .tar.gz to download instead of the GitHub one
#   HERMBASE_NO_LAUNCH  set to 1 to finish without opening an agent
#
# Keep in step with setup.ps1. Keep LF line endings. Everything is in functions, so a
# download that is cut short runs nothing.

repo="mherm011/hermbase-setup" # Where the download comes from.
problems=

step() { printf '  %s\n' "$1"; }
stop() { printf 'Setup stopped: %s\n' "$1" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }
problem() {
    printf '  ! %s\n' "$1"
    problems="$problems  - $1
"
}

# Turns numbers and names into agent names. Fails on anything else.
read_choice() {
    wanted=
    for item in $(printf '%s' "$1" | tr ',' ' '); do
        case $item in
            1|claude) item=claude ;;
            2|codex) item=codex ;;
            3|gemini) item=gemini ;;
            *) echo "Not an option: $item"; return 1 ;;
        esac
        case " $wanted " in *" $item "*) ;; *) wanted="${wanted:+$wanted }$item" ;; esac
    done
    [ -n "$wanted" ]
}

choose_agents() {
    preset=${*:-$HERMBASE_AGENTS}
    if [ -n "$preset" ]; then
        read_choice "$preset" || stop 'choose from: claude, codex, gemini'
        return
    fi
    # Read from the terminal: with "curl | sh", standard input is this script.
    ( : </dev/tty ) 2>/dev/null || stop 'no terminal to ask in. Set HERMBASE_AGENTS, such as "claude codex".'
    while :; do
        echo 'Which agents do you want?  1 claude  2 codex  3 gemini'
        printf 'Numbers or names, separated by spaces: '
        IFS= read -r answer </dev/tty || stop 'no answer'
        read_choice "$answer" && return
    done
}

get_hermbase() {
    printf '\nHermBase folder\n'
    here=
    case $0 in *setup.sh) here=$(cd "$(dirname "$0")" && pwd) ;; esac
    if [ -n "$HERMBASE_DIR" ]; then root=$HERMBASE_DIR
    elif [ -n "$here" ] && [ -f "$here/launch.sh" ]; then root=$here
    else root=$HOME/Documents/HermBase; fi

    if [ -f "$root/AGENTS.md" ] && [ -f "$root/launch.sh" ]; then
        step "Using $root"
    else
        archive=$HERMBASE_ARCHIVE
        if [ -z "$archive" ]; then
            archive=https://github.com/$repo/archive/refs/heads/main.tar.gz
        fi
        temp=$(mktemp -d) || stop 'could not make a temporary folder'
        mkdir "$temp/files"
        curl -fsSL "$archive" -o "$temp/hermbase.tar.gz" || stop "could not download $archive"
        tar -xzf "$temp/hermbase.tar.gz" -C "$temp/files" --strip-components=1 || stop 'could not unpack the download'
        (cd "$temp/files" && find . -type f) | while IFS= read -r file; do
            file=${file#./}
            [ -e "$root/$file" ] && continue
            mkdir -p "$(dirname "$root/$file")" && cp "$temp/files/$file" "$root/$file" || exit 1
        done || stop "could not copy files to $root"
        step "Downloaded to $root"
    fi
    for folder in HermBot Public/notebook Public/projects Private; do
        [ -d "$root/$folder" ] || mkdir -p "$root/$folder" || stop "could not create $root/$folder"
    done
    root=$(cd "$root" && pwd)

    # Settings use ~ when HermBase is under the home folder, as README.md does.
    case $root in
        "$HOME"/*) root_path="~/${root#"$HOME"/}"; claude_path=$root_path ;;
        *) root_path=$root; claude_path=/$root ;;
    esac
}

# write_settings FILE MARKER: saves standard input as FILE if there is no such file.
# An existing file counts as set if it contains MARKER. Otherwise it is left alone.
write_settings() {
    if [ ! -s "$1" ]; then
        mkdir -p "$(dirname "$1")" && cat > "$1" && step "Wrote $1" && return
        problem "Could not write $1"
    elif grep -F -- "$2" "$1" >/dev/null; then
        step "$1 is already set"
    else
        problem "$1 already exists, so it was left alone. Add the settings by hand from README.md."
    fi
}

claude_settings() {
    printf '\nClaude Code settings\n'
    write_settings "$HOME/.claude/settings.json" "Read($claude_path/Private/**)" <<EOF
{
  "permissions": {
    "deny": [
      "Read($claude_path/Private)",
      "Read($claude_path/Private/**)",
      "Edit($claude_path/Private)",
      "Edit($claude_path/Private/**)"
    ]
  },
  "pluginConfigs": {
    "cc-plugin-agents-md@builtin": {
      "options": {
        "instructionFiles": "claude-md-or-agents-md"
      }
    },
    "agents-md@builtin": {
      "options": {
        "instructionFiles": "claude-md-or-agents-md"
      }
    }
  }
}
EOF
}

codex_settings() {
    printf '\nCodex settings\n'
    write_settings "$HOME/.codex/config.toml" "\"$root_path/Private\" = \"deny\"" <<EOF
project_doc_fallback_filenames = []
default_permissions = "hermbase"

[permissions.hermbase]
description = "Workspace access, with HermBase/Private closed"
extends = ":workspace"

[permissions.hermbase.filesystem]
"$root_path/Private" = "deny"
EOF
}

gemini_settings() {
    printf '\nGemini CLI settings\n'
    write_settings "$HOME/.gemini/settings.json" '"AGENTS.md"' <<'EOF'
{
  "context": {
    "fileName": ["AGENTS.md"]
  }
}
EOF
    name=$(printf '%s' "${root##*/}" | sed 's/[.+]/\\&/g')
    write_settings "$HOME/.gemini/policies/hermbase-private.toml" 'Private' <<EOF
[[rule]]
toolName = ["read_file", "read_many_files", "list_directory", "glob", "grep_search", "write_file", "replace"]
argsPattern = '$name[/\\\\\\\\]+Private'
decision = "deny"
priority = 900
denyMessage = "HermBase/Private is closed."

[[rule]]
toolName = "run_shell_command"
argsPattern = '$name[/\\\\\\\\]+Private'
decision = "deny"
priority = 900
denyMessage = "HermBase/Private is closed."
EOF
}

# Installers must not read standard input: with "curl | sh" that is the rest of this script.
install_agent() {
    printf '\nInstall %s\n' "$1"
    if have "$1"; then step 'Already installed'; return; fi
    case $1 in
        claude) installer=$(curl -fsSL https://claude.ai/install.sh) && bash -c "$installer" </dev/null ;;
        codex) installer=$(curl -fsSL https://chatgpt.com/codex/install.sh) && sh -c "$installer" </dev/null ;;
        gemini)
            if ! have npm && have brew; then
                step 'Installing Node.js, which Gemini CLI needs'
                brew install node </dev/null
            fi
            if ! have npm; then
                problem 'gemini needs Node.js 20 or later. Install it from https://nodejs.org, then run setup again.'
                return
            fi
            npm install -g @google/gemini-cli </dev/null
            ;;
    esac
    if have "$1"; then step 'Installed'
    else problem "$1 did not install. See README.md, then run setup again."; fi
}

# Adds a line to the shell's startup file once.
add_startup_line() {
    if [ -f "$startup" ] && grep -Fx -- "$1" "$startup" >/dev/null; then return; fi
    printf '\n%s\n' "$1" >> "$startup" && step "Added to $startup: $1"
}

launch_command() {
    printf '\nlaunch command\n'
    case ${SHELL##*/} in
        zsh) startup=$HOME/.zshrc ;;
        bash) if [ "$(uname)" = Darwin ]; then startup=$HOME/.bash_profile; else startup=$HOME/.bashrc; fi ;;
        *)
            problem "Add this to your shell's startup file: alias launch='sh \"$root/launch.sh\"'"
            return
            ;;
    esac
    # Claude Code and Codex install to ~/.local/bin, which is not always on PATH.
    [ "$local_bin_added" = 1 ] && add_startup_line 'export PATH="$HOME/.local/bin:$PATH"'
    add_startup_line "alias launch='sh \"$root/launch.sh\"'"
    step 'Ready. Type launch in any new terminal.'
}

main() {
    have curl || stop 'curl is needed'
    choose_agents "$@"
    get_hermbase

    # Settings come before installs, while a new machine has no files to merge with.
    for agent in $wanted; do "${agent}_settings"; done

    local_bin_added=0
    case ":$PATH:" in
        *":$HOME/.local/bin:"*) ;;
        *) PATH=$HOME/.local/bin:$PATH; export PATH; local_bin_added=1 ;;
    esac
    for agent in $wanted; do install_agent "$agent"; done
    launch_command

    echo
    if [ -n "$problems" ]; then
        printf 'Finished, but these need attention:\n%s' "$problems"
    else
        echo 'HermBase is ready. An agent asks you to sign in the first time it opens.'
    fi

    ready=
    for agent in $wanted; do have "$agent" && ready="${ready:+$ready }$agent"; done
    [ -n "$ready" ] && [ "$HERMBASE_NO_LAUNCH" != 1 ] || return 0
    ( : </dev/tty ) 2>/dev/null || return 0
    case $wanted in
        *' '*) exec sh "$root/launch.sh" </dev/tty ;;
        *) exec sh "$root/launch.sh" "$ready" </dev/tty ;;
    esac
}

main "$@"
