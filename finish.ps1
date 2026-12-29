# Finishes a task: merges its branch into develop and master, deletes it, and adds a line to HermBot/log.md.
# Agents run it from the project's folder, once everything is committed and checked:
#   powershell -ExecutionPolicy Bypass -File finish.ps1 "test1" "What changed, in plain words"
# The first text is the log's Dir. It stops before changing anything if something is not ready.
#
# Keep in step with finish.sh. Keep this file ASCII: Windows PowerShell misreads other characters.
param([string]$Dir, [string]$Text)
function Stop-Finish([string]$Why) { [Console]::Error.WriteLine("Not finished: $Why"); exit 1 }
if (-not $Dir -or -not $Text) { Stop-Finish 'give the Dir and the text for the log.' }
if ("$Dir$Text".Contains('|')) { Stop-Finish 'the log text cannot hold a |.' }
$base = (Resolve-Path "$PSScriptRoot\..\..").Path
$repo = git rev-parse --show-toplevel
if ($LASTEXITCODE) { exit 1 }
$repo = (Resolve-Path $repo).Path
$branch = git branch --show-current
$same = $repo -eq $base

function Test-Ready([string]$Folder) { if (git -C $Folder status --porcelain) { Stop-Finish "$Folder has changes that are not committed." } }
if ($branch -notmatch '^(feature|hotfix)/') { Stop-Finish "$branch is not a task's branch." }
Test-Ready $repo
Test-Ready $base
if (-not $same -and (git -C $base branch --show-current) -ne 'develop') { Stop-Finish 'HermBase is on the branch of another task. Merge and log by hand.' }

$trailer = (git log -1 '--format=%(trailers:key=Co-Authored-By)') -join "`n"
# Messages go through a file inside .git, because Windows PowerShell breaks quotes in what it passes to other programs.
function Save-Note([string]$Folder, [string]$Note) {
  $file = "$(git -C $Folder rev-parse --absolute-git-dir)/FINISH_MSG"
  [IO.File]::WriteAllText($file, "$Note`n`n$trailer`n")
  $file
}
function Merge-Branch([string]$Folder, [string]$Into, [string]$From) {
  git -C $Folder switch -q $Into
  if (-not $LASTEXITCODE) { $file = Save-Note $Folder "Merge $From"; git -C $Folder merge -q --no-ff $From -F $file }
  if ($LASTEXITCODE) { Stop-Finish "$From could not be merged into $Into in $Folder." }
}
function Add-Log {
  $log = "$base\HermBot\log.md"
  if (-not (Test-Path -LiteralPath $log)) { [IO.File]::WriteAllText($log, "Date|Time|Dir|Change`n-|-|-|-`n") }
  [IO.File]::AppendAllText($log, "$(Get-Date -Format 'yyyy-MM-dd|HH:mm')|$Dir|$Text`n")
  git -C $base add HermBot/log.md
  $file = Save-Note $base "Log: $Text"
  git -C $base commit -q -F $file
  if ($LASTEXITCODE) { Stop-Finish 'the log line could not be committed.' }
}
if ($same) { Add-Log }
if ($branch -like 'feature/*') { Merge-Branch $repo develop $branch; Merge-Branch $repo master develop }
else { Merge-Branch $repo master $branch; Merge-Branch $repo develop $branch }
git -C $repo switch -q develop
if (-not $LASTEXITCODE) { git -C $repo branch -qd $branch }
if ($LASTEXITCODE) { Stop-Finish "$branch is merged but could not be deleted." }
if (-not $same) { Add-Log; Merge-Branch $base master develop; git -C $base switch -q develop }
"Merged $branch into develop and master, and logged it."
