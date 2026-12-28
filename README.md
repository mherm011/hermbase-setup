# HermBase

A workspace for AI agents. Type `launch` in a terminal, pick an agent, and tell it which folder to work in. Works with Claude Code, Codex, and Gemini CLI on Windows, Mac, and Linux.

- **[Quick setup](#quick-setup):** one command does everything.
- **[Manual setup](#manual-setup):** the same steps by hand, at the bottom of this file.

## Quick setup

**Windows**, in PowerShell:

```powershell
irm https://raw.githubusercontent.com/mherm011/hermbase-setup/main/setup.ps1 | iex
```

**Mac or Linux:**

```sh
curl -fsSL https://raw.githubusercontent.com/mherm011/hermbase-setup/main/setup.sh | sh
```

This asks which agents you want, downloads HermBase to your `Documents` folder, installs and configures the agents, adds the `launch` command, and opens your agent. Sign in to each agent the first time it opens.

If you already have the HermBase folder, run setup from inside it instead: `powershell -ExecutionPolicy Bypass -File setup.ps1` on Windows, or `sh setup.sh` on Mac and Linux.

- **Your own files are not in the download.** Copy `Private` and `Public` over yourself.
- **You can run setup again,** for example to add an agent. It never overwrites a HermBase file.
- **Existing agent settings:** Windows setup backs them up and merges the new ones when it safely can. Otherwise setup leaves the file alone and asks you to add the settings by hand from [Manual setup](#manual-setup).

## Use launch

- `launch`: opens your agent. If more than one is installed, it asks which. Enter picks the last one you used.
- `launch codex`: opens that agent directly. The names are `claude`, `codex`, and `gemini`.
- `launch tree`: prints the folder tree.

The agent shows your folders and asks which one to work in. Answer with a name, or a name and a request:

```
test1: add a login page
```

The folder stays set until you change it, such as "switch to notebook", or end the session. Without one, the agent only chats and reads. It asks for a folder before it writes any files.

## If something does not work

- **`launch` is not found, or an agent is missing from the menu:** open a new terminal. If that does not help, run setup again.
- **The agent does not follow the HermBase rules:** trust the folder if the agent asks, then start a new session.

## Change HermBase

`AGENTS.md` holds the rules agents follow. The scripts come in pairs, `.ps1` for Windows and `.sh` for Mac and Linux, so make each change in both. If you change a setting in this file, change it in the `setup` scripts too.

New machines download the public copy at [mherm011/hermbase-setup](https://github.com/mherm011/hermbase-setup). To update it, ask an agent to publish. Only `AGENTS.md`, `README.md`, and the four scripts belong there, never `Private` or `Public`.

## Manual setup

1. Put the HermBase folder in `Documents`. If you put it elsewhere, change the path in the steps below.
2. Install at least one agent, sign in, and add its settings. If a settings file already exists, merge these into it. On Mac and Linux, `%USERPROFILE%` means `~`.
3. Add the `launch` command.
4. Open a new terminal and run `launch`. Trust the folder if the agent asks.

### Claude Code

Needs version 2.1.285 or later.

- Windows: `irm https://claude.ai/install.ps1 | iex`
- Mac or Linux: `curl -fsSL https://claude.ai/install.sh | bash`

`%USERPROFILE%\.claude\settings.json`:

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
    }
  }
}
```

### Codex

- Windows: `irm https://chatgpt.com/codex/install.ps1 | iex`
- Mac or Linux: `curl -fsSL https://chatgpt.com/codex/install.sh | sh`

`%USERPROFILE%\.codex\config.toml`:

```toml
project_doc_fallback_filenames = []

default_permissions = "hermbase"

[permissions.hermbase]
description = "Workspace access, with HermBase/Private closed"
extends = ":workspace"

[permissions.hermbase.filesystem]
"~/Documents/HermBase/Private" = "deny"
```

### Gemini CLI

Needs Node.js 20 or later. Install with `npm install -g @google/gemini-cli`.

`%USERPROFILE%\.gemini\settings.json`:

```json
{
  "context": {
    "fileName": ["AGENTS.md"]
  }
}
```

`%USERPROFILE%\.gemini\policies\hermbase-private.toml`:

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

### The launch command

Windows, once in PowerShell:

```powershell
Set-Content "$env:LOCALAPPDATA\Microsoft\WindowsApps\launch.cmd" -Encoding ASCII -Value @(
  '@echo off'
  'powershell -NoProfile -ExecutionPolicy Bypass -File "%USERPROFILE%\Documents\HermBase\launch.ps1" %*'
)
```

Mac or Linux, at the end of `~/.zshrc` or `~/.bashrc`:

```sh
alias launch='sh "$HOME/Documents/HermBase/launch.sh"'
```
