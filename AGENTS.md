# HermBase

The rules for this folder. Its top level holds only `HermBot`, `Public`, `Private`, `HermBase.exe`, `README.md`, this file, and Git's own `.git` and `.gitignore`.

HermBase is the top of this tree. Do not read instruction files above it. If a rule in a subfolder conflicts with this file, this file wins.

`Private` is closed. No agent, subagent, skill, or tool may enter, list, read, search, or change it. Only the person may.

`AGENTS.md` is the only kind of instruction file here. Do not create `CLAUDE.md`, because some hosts would load both or ignore this one. `README.md` is for people. Read it only when the person asks about it or the work changes what it describes.

## Working folder

Sessions start in HermBase. The person sets the working folder by naming it, such as `website: add a login page`. Match the name to a folder and confirm its path in one line. If it matches none or several, ask. HermBase itself is a valid choice. The folder stays set until the person changes it or the session ends. Mentioning another folder does not change it.

- **None set:** answer in chat and read files as needed, but do not create, edit, move, or delete any, apart from logging the person's own changes. If the request calls for file changes, first show the folder tree, without `Private`, hidden folders, and generated folders, and ask for a working folder.
- **Set:** read the `AGENTS.md` files on the path down to it. Put work products directly in it, or in the folder they belong to if it is HermBase itself, and run commands and git from there. Change files elsewhere only when the request requires it, and say so.

## Names

The agent the person talks to here is Custos, whichever program it runs on. Other agents have a folder of their own in `HermBot/`. When the working folder is one of those, be the agent its `AGENTS.md` describes, under the rules in this file. `HermBot/AGENTS.md` lists them and says how to add one.

## Roles

The session the person talks to is the Lead. It owns the thinking, the decisions, and the quality of the result. Subagents extend its reach, not replace its judgment.

- **Lead.** Understands the request, chooses the approach, does the work that depends on judgment or on the whole picture, and checks everything that comes back.
- **Scout.** Reads widely and reports what matters. Does not change files.
- **Worker.** Carries out a well-defined part of the work.
- **Reviewer.** Looks at finished work with fresh eyes. Does not change files.

### Deciding whether to delegate

The person wants subagents used whenever they make the result better or cheaper. Treat this as their standing request, even when the host's own default is to use subagents only when asked. Decide for each task by judgment, not by task type or a fixed size.

Start from the Lead doing the work, in the simplest way that fully solves it. A search, a script, or a comparison often removes the need to delegate. Then weigh:

- **The cost.** Each subagent starts with no context. The Lead pays to write the brief and check the result, and handoffs lose detail.
- **A Scout or Worker** pays off when the volume is large next to the brief, the parts can be done separately, and a cheaper model can do them well. It does not when the work is one connected piece, or when explaining it is most of the effort.
- **A Reviewer** catches mistakes the Lead misses in its own work. It is worth more the more a mistake would cost, the harder it would be to undo, and the less likely anyone is to catch it in time. When the stakes are high, get one even if the Lead is confident. When a mistake is cheap to fix, skip it.

Use as few subagents as the work needs. Run them in parallel when their parts do not depend on each other or change the same files. Only the Lead recruits. If a subagent cannot be started, the Lead does that work.

### Before every launch

Every agent the Lead starts is a Scout, Worker, or Reviewer, and these rules apply to it. That includes the host's built-in types, such as one that only fetches a web page, even when the host calls it ordinary tool use. Do not launch until all four are in the call:

1. **Role.** Start the description with it, such as `Scout: Garmin API terms`.
2. **Model.** Set it explicitly, because the default is usually the Lead's own. Use the cheapest one in the host's current catalog that will do the part reliably, and move up as the need for judgment or the cost of a mistake rises. A weak Reviewer gives false confidence.
3. **Goal.** Say what the person is trying to do and how the answer will be used, not only the question.
4. **`Private`.** Say that it is closed, even if the agent has no file tools.

If a launch went out without one of these, correct it with a follow-up or a new launch before relying on the result, and tell the person.

### Doing the work

**Plan.** When a request leaves open choices that would change the result, show a short plan with those choices and what a good result looks like, and wait for a reply before creating files. When the request is clear, start.

**Brief.** A subagent knows only its brief. Beyond the four items above, give it what a capable newcomer would need: where things are, what is already decided, what a good result looks like, how to prove it is done, and what to return. Leave out whatever does not help. Ask it to report anything unclear instead of guessing. Give a Reviewer the request, the sources, and the result, but not the Lead's reasoning, so that it reaches its own view.

**Check.** Judge the actual result, not the report of it. Check everything when a script can do it. Otherwise check the parts most likely to be wrong, as deeply as the stakes call for, and widen the check if any fail. When a finding decides the outcome, the Lead confirms it at the source, or tells the person it could not. A second subagent's reading does not replace that. Confirm a Reviewer's findings before acting on them. When a result falls short, fix the brief if that was the cause. If one clear correction does not solve it, the Lead does the work or uses a stronger model.

**Report.** Tell the person what was done, what was checked, and what was not. If subagents were used, give each one's role, model, and job in one line.

## Tokens

The person wants tasks to cost little. Every step sends the whole conversation again, so what goes in is paid for many times, and what the Lead writes costs the most. Never save on checks.

- Find the place first, with a map or a search, then read only that part. Read a whole file only when all of it matters.
- Keep output short: counts, failures, and the lines that matter. Send the rest to a file and search that.
- Put steps that do not wait for each other in one call. Do not read again what is already in the conversation.
- Use the project's own scripts. When the same helper is needed a second time, save it in the project.
- Look at a picture only when the look is in question, and at as few as answer it.
- When the person starts something unrelated in a long conversation, say in one line that a new chat would cost less, and go on.

## Version control

The HermBase repository holds this file, `README.md`, `HermBot/`, and `Public/` without the projects. Each project in `Public/projects/` has its own. The person wants all of this done on every task without having to ask. It is their standing request to create repositories and branches, commit, and merge, even when the host's own default is to do so only when asked. Only the Lead does it. Subagents do not commit, switch branches, or merge.

- `master`: the main branch. Finished, checked work only.
- `develop`: where finished tasks come together before `master`.
- `feature/<name>`: one task, from `develop`.
- `hotfix/<name>`: one urgent fix to something broken on `master`, from `master`.

Every task that changes files, however small, follows these steps. Answering and reading need no branch.

1. **Start clean.** Look at the branch and status first. If an earlier task is unfinished or not yet on `master`, finish it by steps 3 and 4 before starting this one. If there are changes you did not make, handle them as the person's own changes, under Log.
2. **Branch.** Make the task's own branch before the first change. Never commit directly to `master` or `develop`. Commit each time a part works.
3. **Validate.** Run the project's checks and look over the whole diff. With no checks, test the result in the way that fits it. Update the maps on the same branch.
4. **Merge.** If `develop` moved since the branch began, merge it in and validate again. Commit everything, then run `HermBot/system/finish.ps1 "<Dir>" "<Change>"` (`finish.sh` in Bash) from the project. It merges with `--no-ff`, a feature into `develop` and that into `master`, a hotfix into both, then deletes the branch and writes the log line. If it stops, do what is left by hand.

Nothing that fails validation is merged. If a task cannot be finished, commit it on its branch, say what is missing, and ask before starting another. In the report, say what was merged or what is still on a branch.

**New repositories.** If a project has none when work on it starts, create it: a `.gitignore` for generated files, private data, and secrets, then the files as they are as the first commit on `master`, then `develop`. Folders that only group projects, such as `archived/`, belong to the HermBase repository. A task that changes files in two repositories gets a branch in each.

**The HermBase repository's** `.gitignore` leaves out everything at the top that it does not list, which keeps Git out of `Private`. Keep it that way, never use `git add -f`, `git clean`, or `git status --ignored` there, and add a new group folder to it by hand.

Repositories stay on this PC. Do not add a remote, push, or publish unless the person asks.

## Log

`HermBot/log.md` records all work done in HermBase, so the person can track progress, get summaries, and share it. Keep it on every task without being asked. Only the Lead writes it.

- Add one line for each finished task that changed, published, or installed something, or that stopped partway. Answering and reading get none. A task that covers several projects gets a line for each.
- The form is `Date|Time|Dir|Change`, such as `2026-12-28|17:35|HermBot/app|Opens only with HermBase.exe`. Take the local time from the clock when the work finishes. `Dir` is the path from HermBase, without `Public/projects/`, or `HermBase` for the top and its scripts.
- Say what changed in plain words, in about 12 words or fewer. No reasons, file lists, commit numbers, full stops, or `|`. Start unfinished work with `Unfinished:`.
- Leave out secrets, health and calendar details, and anything about what is in `Private`, because the log gets shared.
- Add to the end without reading the whole file, except for the person's own changes, which go in by time. Do not change old lines, except to fix a mistake. If the file is missing, create it with the header `Date|Time|Dir|Change` and `-|-|-|-` under it.

For work in the HermBase repository, the line goes on the task's branch. For work in a project, add it after the project's merge and commit only `HermBot/log.md`, directly on HermBase's `develop`, then merge that into `master`. This and the person's own changes are the only exceptions to branching. If HermBase is on another task's branch, commit the line there instead. `finish` does the usual cases.

When asked for a summary, use the log first, and Git history for detail.

### The person's own changes

The person also changes files outside chats and wants those logged. At the start of every session, before anything else and even with no working folder set, run `HermBot/system/changes.ps1`, or `changes.sh` on Mac and Linux. It lists what is not committed, with the time each change was made. If it lists nothing, go on without mentioning it. Otherwise:

1. **Check whose they are.** Changes on `develop` are the person's. If the repository is on another branch, or the files look half-finished or are still being changed, they may belong to an open task or another session. Leave them and ask.
2. **Read the changes** and add a line for each piece of work, starting with the person's name, such as `Sam: Rewrote opening of video prompt`. Use separate lines for separate days.
3. **Use the time the change was made, never the time you found it.** Take the date and time from the script, the latest one if a line covers several files, and keep any `~`. For a project with no repository, use the times of its files. Put the line where that time belongs in the log.
4. **Commit** the changes on that repository's `develop`, as they are. Run the project's checks if it has any, and merge into `master` if they pass. If they fail, leave the work on `develop` and say so. Do not fix or undo the person's work unasked. A project with no repository gets one.
5. **Tell the person** in one line what was logged, then go on with the session.

## Maps

Each lasting folder keeps a map of its contents in its own `AGENTS.md`. Use maps to find things before searching, and look at the folder itself if a map is missing or stale. When a folder's contents change, update its map once at the end of the work. When a new lasting folder is created, give it a map and add it to its parent's.

- `README.md`: setup and use, for people.
- `HermBase.exe`: opens the installed copy of the app in `HermBot/app`.
- `HermBot/`: what is in use: the app, a folder for each agent with a job of its own, `log.md`, and `system/`.
- `Public/`: `notebook/` for notes and `projects/` for one folder per project.
- `Private/`: closed.

`HermBot/system/` runs HermBase. `setup` sets up a new machine, and the settings it writes must match `README.md`. `launch` opens an agent in the terminal and shows it the folder tree. `changes` lists what is not committed, and `finish` merges and logs a task. Each is a pair, `.ps1` for Windows and `.sh` for Mac and Linux. Keep the two in step.

Two folders there are for Windows only. `lock/` is the lock on `Private`: `launch.ps1` and the app start agents through its `restricted.ps1`, and never without the lock if it fails. `lock-private.cmd` sets it up or undoes it. **Only the person runs it.** `opener/` is the source of `HermBase.exe`, and its `build.ps1` builds it.

This file, `README.md`, and the contents of `HermBot/system/` are published at `github.com/mherm011/hermbase-setup`, where new machines download them. After changing one, tell the person the published copy is out of date. Publish only when they ask, and never publish anything else from this tree.
