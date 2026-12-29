# HermBase

A workspace for AI agents. Type `launch` to work in a terminal, or open `HermBase.exe` for the app, a dashboard with your agent, Custos, in it. Then tell the agent which folder to work in. `launch` works with Claude Code and Codex on Windows, Mac, and Linux. The app is for Windows, and Custos runs on Claude or Codex, as you pick in its Settings.

The scripts that run HermBase are in `HermBot/system`.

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

This asks which agents you want, downloads HermBase to your `Documents` folder, installs and configures the agents, adds the `launch` command, builds `HermBase.exe` on Windows, and opens your agent. Sign in to each agent the first time it opens.

If you already have the HermBase folder, run setup from inside it instead: `powershell -ExecutionPolicy Bypass -File HermBot\system\setup.ps1` on Windows, or `sh HermBot/system/setup.sh` on Mac and Linux.

- **Your own files are not in the download.** Copy `Private` and `Public` over yourself. The app is not in it either: copy `HermBot/app` and the agents, such as `HermBot/velox`, the same way, and the hidden `.git` and `.gitignore` at the top of HermBase. Without that `.git`, the app does not offer updates to itself. The app needs [Node.js](https://nodejs.org) 26 or later, and has to be [installed](#use-the-app) once on each device.
- **On Windows, [lock Private](#lock-private) next.** Setup does not do it for you.
- **You can run setup again,** for example to add an agent. It never overwrites a HermBase file, apart from rebuilding `HermBase.exe`.
- **On a device with the older layout,** where the scripts were at the top of HermBase, run the command above again. Then delete the old scripts and the old `lock` folder there, and copy over the new `AGENTS.md` and `README.md`, which setup does not replace. If the app is still in `Public/projects/full-dashboard`, copy over `HermBot/app` and run `install.cmd` there.
- **Existing agent settings:** Windows setup backs them up and merges the new ones when it safely can. Otherwise setup leaves the file alone and asks you to add the settings by hand from [Manual setup](#manual-setup).

## Lock Private

Windows only. Do this once on each device, after copying your files over.

The lock is a Windows permission on `Private`. It refuses agents started by `launch` or the app, and everything they run. You can still open the folder as usual.

1. Close any open agents, and type `/exit` in the app's chats.
2. Double-click `lock-private.cmd` in `HermBot\system\lock`. If Windows warns about a downloaded file, choose **More info**, then **Run anyway**.
3. Read what it says and type `yes`. It locks the folder and tests it. Look for "Done. Windows refused the test program".
4. Run `launch`. If the lock is missing, it says "Private is not locked on this device yet" before the agent opens.

Good to know:

- **Each start checks the lock again.** If it cannot be applied, the agent does not open, and the message says which file is the problem. Files you add to `Private` while an agent is open are locked within a second or so.
- **If you replace `Private`,** such as from a backup, the next start locks the new one.
- **To undo it,** run `.\lock-private.cmd -Undo` in a terminal in that folder.
- **Only `launch` and the app use the lock.** An agent you start another way, such as by typing `claude`, is held back only by its own settings.
- **It is not a guarantee against a hostile program.** One written to get around it could try to act through a Windows service or another program you have open, or leave something behind for you to run later. Read unfamiliar scripts before you approve them.
- **Mac and Linux** have no lock yet. There, agents are held back only by their own settings.

## Use launch

`launch` opens the terminal version, never the app.

- `launch`: opens your agent. If more than one is installed, it asks which. Enter picks the last one you used.
- `launch codex`: opens that agent directly. The names are `claude` and `codex`.
- `launch tree`: prints the folder tree.

The agent shows your folders and asks which one to work in. Answer with a name, or a name and a request:

```
website: add a login page
```

The folder stays set until you change it, such as "switch to notebook", or end the session. Without one, the agent only chats and reads. It asks for a folder before it writes any files.

## Use the app

The app is in `HermBot/app`. Double-click `install.cmd` there once on each device, and again when its `README.md` says so.

Then open `HermBase.exe`. Each time, it opens a page with your dashboard and a new chat. Type `/resume` in the message box to go back to an earlier chat, including those from the terminal. The app's own `README.md` has the rest.

## See what was done

`HermBot/log.md` lists all finished work by date, time, and folder, newest last. Agents keep it up to date. When a chat starts, they also log and commit what you changed yourself since the last one, with the time you changed it. Ask one for a summary, such as "what got done this week", or send the file as it is. It stays on this PC unless you share it.

## If something does not work

- **`launch` is not found, or an agent is missing from the menu:** open a new terminal. If that does not help, run setup again.
- **The agent does not follow the HermBase rules:** trust the folder if the agent asks, then start a new session.
- **`HermBase.exe` is missing:** run setup again, or `HermBot\system\opener\build.ps1`.

## Change HermBase

`AGENTS.md` holds the rules agents follow. The `launch`, `setup`, `changes`, and `finish` scripts come in pairs, `.ps1` for Windows and `.sh` for Mac and Linux, so make each change in both. The lock, in `lock`, and `HermBase.exe`, made from `opener`, are for Windows only. If you change a setting in this file, change it in the `setup` scripts too.

HermBase and each project have their own Git repository, on this PC only. Agents look after them without being asked: each task gets its own branch, and is checked and merged into `master` before the next one starts. This needs [Git](https://git-scm.com), which setup does not install.

New machines download the public copy at [mherm011/hermbase-setup](https://github.com/mherm011/hermbase-setup). To update it, ask an agent to publish. It holds `AGENTS.md`, `README.md`, and what is in `HermBot/system`, all side by side, and never `Private` or `Public`.

## Manual setup

1. Make a `HermBase` folder in `Documents`, with `HermBot`, `Public`, and `Private` in it. Put `AGENTS.md` and `README.md` from the download in `HermBase` itself, and the rest in `HermBot/system`. If you put HermBase elsewhere, change the path in the steps below.
2. Install at least one agent, sign in, and add its settings. If a settings file already exists, merge these into it. On Mac and Linux, `%USERPROFILE%` means `~`.
3. Add the `launch` command.
4. On Windows, [lock Private](#lock-private), and run `HermBot\system\opener\build.ps1` to make `HermBase.exe`.
5. Open a new terminal and run `launch`. Trust the folder if the agent asks.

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

### The launch command

Windows, once in PowerShell:

```powershell
Set-Content "$env:LOCALAPPDATA\Microsoft\WindowsApps\launch.cmd" -Encoding ASCII -Value @(
  '@echo off'
  'powershell -NoProfile -ExecutionPolicy Bypass -File "%USERPROFILE%\Documents\HermBase\HermBot\system\launch.ps1" %*'
)
```

Mac or Linux, at the end of `~/.zshrc` or `~/.bashrc`:

```sh
alias launch='sh "$HOME/Documents/HermBase/HermBot/system/launch.sh"'
```
