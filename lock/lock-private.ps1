# Locks the Private folder against the agents that launch and the HermBase app start, or undoes that.
# Only the person runs this, by double-clicking lock-private.cmd. No agent may.
param([switch]$Undo, [switch]$Yes)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\restricted.ps1"

$folder = Join-Path (Split-Path (Split-Path (Split-Path $PSScriptRoot))) 'Private'

if (-not (Test-Path -LiteralPath $folder -PathType Container)) { Write-Host "There is no folder at $folder."; exit 1 }

if ($Undo) {
  Write-Host "This unlocks $folder, so agents and the programs they run could open it again."
  if (-not $Yes -and (Read-Host 'Type yes to go ahead') -ne 'yes') { Write-Host 'Nothing was changed.'; exit 1 }
  $left = [FolderLock]::Unlock($folder)
  if (Test-Path -LiteralPath $LockNote) { Remove-Item -LiteralPath $LockNote }
  if ($left.Count) { Write-Host "Unlocked, except for these $($left.Count) items:"; $left | ForEach-Object { Write-Host "  $_" }; exit 1 }
  Write-Host 'Private is unlocked.'
  exit 0
}

Write-Host "This tells Windows to refuse $folder to agents started by launch or the HermBase app, and to everything they run."
Write-Host 'You keep full use of it. Only permissions change, not your files. This repeats while an agent is open, to cover files you add. lock-private.cmd -Undo reverses it.'
if (-not $Yes -and (Read-Host 'Type yes to go ahead') -ne 'yes') { Write-Host 'Nothing was changed.'; exit 1 }

$problem = ''
try {
  Lock-Folder $folder
  Lock-Folder $folder  # Again, because every start has to be able to repeat it.
  $null = [IO.Directory]::GetFileSystemEntries($folder)  # The person must still get in.
} catch { $problem = "$_" }
if ($problem) {
  $null = [FolderLock]::Unlock($folder)
  Write-Host "It did not work, so it was undone. $problem"
  exit 1
}
Set-Content -LiteralPath $LockNote -Value (Get-Date -Format s) -Encoding ascii
Write-Host 'Done. Windows refused the test program, and you can still open the folder.'
Write-Host 'Agents that are already open are not covered. Close them, then start them again.'
