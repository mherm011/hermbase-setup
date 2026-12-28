# HermBase

HermBase is the top of this tree. Read instruction files upward only through this folder. Do not read above HermBase.

Child rules must not disagree with this file. When rules conflict, this file wins.

## Private

`Private` is closed. No agent, subagent, skill, or tool may enter it, list it, read it, search it, or change it. Only the person using HermBase may access `Private`. Do not map its contents.

## Instruction files

Edit only `AGENTS.md`. Do not create or keep a separate `CLAUDE.md` or `GEMINI.md` copy. A second file with the same instructions makes some hosts load that text twice.

- Codex reads `AGENTS.md`.
- Claude Code is set to read `AGENTS.md` when no `CLAUDE.md` is present.
- Gemini CLI is set to read `AGENTS.md`. It still reads `GEMINI.md` if that file exists, so do not create one.

Do not read `README.md` files during agent work unless the person asks about them or the work changes what they describe. Those files are for people.

## Working folder

Sessions start in HermBase, usually with the `launch` command, which shows the folder tree and asks for a working folder.

The person sets the working folder by naming it, such as `test1: add a login page`. Match the name against the folder tree and confirm the path in one line. If the name matches no folder or more than one, ask. HermBase itself is a valid choice.

The working folder stays set until the person explicitly changes it, such as "switch to notebook", or the session ends. Mentioning or reading another folder does not change it.

If no folder is set, assume no output files are needed. Answer in chat and read files as needed, but do not create, edit, move, or delete any. If the request warrants file changes, show the folder tree and ask the person to select a working folder before starting that work.

When a folder is set, read the `AGENTS.md` files on the path from HermBase down to it. Write work products there, and run project commands and git from there. Do not create an `outputs` folder for them. Change files elsewhere only when the request requires it, and say so.

Git stays inside individual projects.

When the person asks to see the folders, show the tree without `Private`, hidden folders, or generated folders.

## Roles

The session the person talks to is the Lead. It does the critical thinking and most of the work. It recruits a subagent only when that saves more than writing the brief and checking the result costs. If the brief takes about as much thought as the task, the Lead does the task.

Pick models from the host's current catalog at runtime. Do not pin model names.

- **Lead.** Strong model. Understands the request, plans, decides, does judgment-heavy, tricky, or small work, writes briefs, and checks every result. Answers for the final quality.
- **Scout.** Cheap model. Reads a lot to find a little, then reports findings with file paths or sources. Does not change files.
- **Worker.** Mid-tier model. Does work that is well specified and large, repetitive, or parallel.
- **Reviewer.** Strong model. Takes a fresh look at finished work. Does not change files.

Only the Lead recruits. Run subagents in parallel only when their jobs are independent and do not change the same files. If a subagent cannot be started, the Lead does that work.

### Plan

For larger work, show the person a short plan before starting and wait for a reply. State what a good result looks like. If that is unclear and the answer would change the work, ask.

### Brief

Every brief gives:

- the goal and why it matters
- exact paths, and the working folder
- decisions already made, and constraints
- what done means, and how to prove it
- that `Private` is closed

Leave out the chat history and anything the role does not need. A subagent that meets a decision the brief does not cover reports back instead of guessing.

### Check

A Worker returns what it changed, the checks it ran with their results, and anything it is unsure of. The Lead checks the actual result, not the claim: run the code, open the key sources, read the changed files.

If a result fails, send it back once with a specific correction. If it fails again, the Lead does the work or gives it to a stronger model.

### Review

Recruit a Reviewer only when the work is hard to undo, is going to other people, or is difficult to test, or when the person asks. Give it the request, the result, and what done means, but not the Lead's reasoning. The Lead decides what to do with its findings.

### Report

Tell the person what was done, what was checked, and what was not. If subagents were used, say which in one line.

## Maps

A durable folder keeps a map of its contents in its own `AGENTS.md`. Durable folders are lasting places in this tree: HermBase, `Public`, `notebook`, `projects`, and each project folder. Temporary work folders and generated output are not durable.

When a new durable folder is created, give it a map and add it to its parent's map. Skip `Private`, skill internals, and generated output folders.

Use maps to find material before searching. Send a Scout only when a map is missing or stale and looking directly would take a lot of reading.

After a folder's contents change, update its map once at the end of the work.

## Map

- `AGENTS.md`: HermBase rules, roles, and this map.
- `README.md`: quick and manual setup for a new machine, and how to use `launch`.
- `setup.ps1` (Windows) and `setup.sh` (Mac and Linux): set up a new machine with one command. Keep the two in step, and keep the settings they write in step with `README.md`.
- `launch.ps1` (Windows) and `launch.sh` (Mac and Linux): the `launch` command. Opens an agent here and shows it the folder tree. Keep the two in step.
- `HermBot/`: empty. Reserved for future agent workflows.
- `Public/`: `notebook/` for notes and `projects/` for one folder per project.
- `Private/`: closed. Do not enter.

The six files in this map, not the folders, are also published at `github.com/mherm011/hermbase-setup`, which new machines download from. After changing one, tell the person that the published copy is out of date. Publish only when they ask.
