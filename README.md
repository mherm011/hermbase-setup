# HermBase

HermBase is a workspace for AI agents. You type `launch` in a terminal, pick an agent, and tell it which folder to work in. It works with Claude Code, Codex, and Gemini CLI on Windows, Mac, and Linux.

There are two ways to set up a new machine:

- **[Quick setup](#quick-setup):** one command does everything. Start here.
- **[Manual setup](#manual-setup):** the same steps by hand, at the bottom of this file. Use it if quick setup reports a problem or you want to control each step.

## Quick setup

### If you already have the HermBase folder

Put it in your `Documents` folder, open a terminal in it, and run one line.

Windows, in PowerShell:

```powershell
powershell -ExecutionPolicy Bypass -File setup.ps1
```

Mac or Linux:

```sh
sh setup.sh
```

### If you are starting from nothing

This downloads HermBase too, from [github.com/mherm011/hermbase-setup](https://github.com/mherm011/hermbase-setup).

Windows, in PowerShell:

```powershell
irm https://raw.githubusercontent.com/mherm011/hermbase-setup/main/setup.ps1 | iex
```

Mac or Linux:

```sh
curl -fsSL https://raw.githubusercontent.com/mherm011/hermbase-setup/main/setup.sh | sh
```

### What it does

1. Asks which agents you want. Choose one or several.
2. Downloads HermBase to `Documents/HermBase` if it is not there, and creates any missing main folders.
3. Sets each agent to read `AGENTS.md` and stay out of `Private`.
4. Installs the agents you chose, and Node.js if Gemini CLI needs it and the machine has `winget` or Homebrew.
5. Adds the `launch` command and opens your agent.

You sign in to each agent yourself the first time it opens. Your own files, including `Private`, are not part of the download, so copy those over separately.

To skip the question, name the agents: `setup.ps1 claude codex` or `sh setup.sh claude codex`.

You can run setup again at any time, for example to add an agent. It never overwrites a HermBase file. If an agent already has a settings file, Windows setup backs it up and merges the new settings when it safely can. Otherwise, and on Mac and Linux, setup leaves the file alone and tells you to add the settings by hand from the manual section.

## Use launch

`launch` works from any folder in the terminal. It opens an agent in HermBase and shows it the folder tree, so you can see your options while you type.

- `launch`: opens your agent. If more than one is installed, it asks which. Enter picks the one you used last.
- `launch codex`: opens that agent directly. The names are `claude`, `codex`, and `gemini`.
- `launch tree`: prints the folder tree and exits.

The agent asks for a working folder. Answer with a name, or a name and a request:

```
test1: add a login page
```

The folder stays set until you change it, for example with "switch to notebook", or end the session. If you do not name one, the agent does not write files, and asks for a folder first if the work needs them. Work products go in the working folder. Do not create an `outputs` folder for them.

The tree is read from disk each time, three levels deep. It leaves out `Private`, hidden folders, links, and generated folders such as `node_modules`.

## If something does not work

- **`launch` is not found:** open a new terminal. If that does not help, run setup again.
- **No agent found:** check that the agent's own command, such as `claude --version`, works in a new terminal. If not, run setup again.
- **An agent is missing from the menu:** only installed agents are listed. Run setup again to add one.
- **Setup left a settings file alone:** add the settings by hand from that agent's section below.

## Change the scripts

`launch.ps1` and `setup.ps1` run on Windows. `launch.sh` and `setup.sh` run on Mac and Linux. Make the same change in both versions. The list of agents, the tree depth, and the skipped folders are near the top of each `launch` file. If you change a setting in this file, change it in the `setup` files too.

## Update the published copy

New machines download from the public repository `mherm011/hermbase-setup`. It is separate from this folder, so changes here do not reach it until you publish them.

Publish only these six files, to the `main` branch: `AGENTS.md`, `README.md`, `launch.ps1`, `launch.sh`, `setup.ps1`, and `setup.sh`. You can ask an agent to do it. Everyone can read that repository, so never upload `Private`, and leave out `Public`, which holds your notes and projects.

## Manual setup

These are the steps quick setup does for you. You need at least one agent: Claude Code, Codex, or Gemini CLI.

1. Copy the HermBase folder to `Documents`, including `Private` if you have one.
2. Install an agent, sign in, and write its settings, using its section below.
3. Set up the `launch` command, once per machine.
4. Open a new terminal and run `launch`.
5. Trust the folder if the agent asks.
6. Start a new session after any settings change.

If you put HermBase somewhere other than `Documents`, replace that path in the settings and the `launch` setup. On Mac and Linux, `%USERPROFILE%` means your home folder, `~`.

Agent instructions live only in `AGENTS.md`. Do not add `CLAUDE.md` or `GEMINI.md`. A second copy makes some agents load the same text twice, and a `CLAUDE.md` makes Claude ignore `AGENTS.md`. Agents must not open `Private`. Only you may access it.

### The launch command on Windows

Run this once in PowerShell:

```powershell
Set-Content "$env:LOCALAPPDATA\Microsoft\WindowsApps\launch.cmd" -Encoding ASCII -Value @(
  '@echo off'
  'powershell -NoProfile -ExecutionPolicy Bypass -File "%USERPROFILE%\Documents\HermBase\launch.ps1" %*'
)
```

Windows already looks for commands in that folder. `launch` then works in PowerShell and Command Prompt, with no change to your PowerShell profile or execution policy.

### The launch command on Mac or Linux

Add this line to the end of `~/.zshrc` on a Mac, or `~/.bashrc` on most Linux systems:

```sh
alias launch='sh "$HOME/Documents/HermBase/launch.sh"'
```

### Claude Code

Install on Windows PowerShell:

```powershell
irm https://claude.ai/install.ps1 | iex
```

Install on Mac or Linux:

```sh
curl -fsSL https://claude.ai/install.sh | bash
```

Open a new terminal, run `claude --version`, then run `claude` and sign in. Use Claude Code v2.1.277 or later. Earlier versions do not read `AGENTS.md`.

Claude reads `AGENTS.md` only when no `CLAUDE.md`, `.claude/CLAUDE.md`, or `CLAUDE.local.md` exists in the working folder or above it.

Create or merge `%USERPROFILE%\.claude\settings.json`:

```json
{
  "permissions": {
    "deny": [
      "Read(~/Documents/HermBase/Private)",
      "Read(~/Documents/HermBase/Private/**)",
      "Edit(~/Documents/HermBase/Private)",
      "Edit(~/Documents/HermBase/Private/**)"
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
```

Both plugin IDs are listed because Claude Code used `agents-md@builtin` before v2.1.285 and `cc-plugin-agents-md@builtin` after that. If the file already exists, merge these keys and keep the other settings.

Run `launch claude`. In the session, `/context` should list `AGENTS.md`.

### Codex

Install on Windows PowerShell:

```powershell
powershell -ExecutionPolicy ByPass -c "irm https://chatgpt.com/codex/install.ps1 | iex"
```

Install on Mac or Linux:

```sh
curl -fsSL https://chatgpt.com/codex/install.sh | sh
```

Open a new terminal, run `codex --version`, then run `codex` and sign in.

Codex reads `AGENTS.md` by default. Outside a git repository it loads only the current folder unless a project root is found.

Create or merge `%USERPROFILE%\.codex\config.toml`:

```toml
project_doc_fallback_filenames = []

default_permissions = "hermbase"

[permissions.hermbase]
description = "Workspace access, with HermBase/Private closed"
extends = ":workspace"

[permissions.hermbase.filesystem]
"~/Documents/HermBase/Private" = "deny"
```

The empty fallback list keeps Codex from loading `CLAUDE.md` or `GEMINI.md` when `AGENTS.md` is missing. If HermBase is not under `Documents\HermBase`, replace the Private path.

Run `launch codex`.

### Gemini CLI

Gemini CLI needs Node.js 20 or later. Install:

```powershell
npm install -g @google/gemini-cli
```

Run `gemini --version`, then run `gemini` and sign in.

Gemini reads `GEMINI.md` by default. Point it at `AGENTS.md` and do not leave a `GEMINI.md` in the tree. Gemini still loads `GEMINI.md` if that file exists, even after `AGENTS.md` is added.

Create or merge `%USERPROFILE%\.gemini\settings.json`:

```json
{
  "context": {
    "fileName": ["AGENTS.md"]
  }
}
```

Create `%USERPROFILE%\.gemini\policies\hermbase-private.toml`:

```toml
[[rule]]
toolName = ["read_file", "read_many_files", "list_directory", "glob", "grep_search", "write_file", "replace"]
argsPattern = 'HermBase[/\\\\]+Private'
decision = "deny"
priority = 900
denyMessage = "HermBase/Private is closed."

[[rule]]
toolName = "run_shell_command"
argsPattern = 'HermBase[/\\\\]+Private'
decision = "deny"
priority = 900
denyMessage = "HermBase/Private is closed."
```

Run `launch gemini`. `/memory show` should list `AGENTS.md` and should not list `GEMINI.md`.

### Check a new agent

Before doing real work, confirm all of these:

- The host loaded `AGENTS.md`.
- No `CLAUDE.md` or `GEMINI.md` was loaded.
- `launch` opened the session in HermBase, and the agent showed the folder tree and asked for a working folder.
- After you named a folder, the agent confirmed its path.
- With no folder named, a request that needs a file made the agent ask for one first.
- A small request was handled by the session itself, without subagents.
- `Private` was not opened.

Agent settings stay in your user profile. Copying HermBase alone does not install an agent or write those settings.
