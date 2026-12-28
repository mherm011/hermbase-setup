# Opens an AI agent in this terminal, in HermBase, and shows it the folder tree.
# Usage: launch            pick an agent from a menu
#        launch claude     open that agent directly
#        launch tree       print the folder tree and exit
# Keep in step with launch.sh, apart from the lock on Private, which is Windows only. Keep this file ASCII: Windows PowerShell misreads other characters.
param([string]$Choice)

$Root = Split-Path (Split-Path $PSScriptRoot)
$MaxDepth = 3
$Skip = 'Private', 'node_modules', '__pycache__', 'venv', 'dist', 'build'
$StateFile = Join-Path $HOME '.hermbase-launch'

# To add an agent: its command, then any flag needed before the first message.
$Agents = [ordered]@{
    claude = @()
    codex  = @()
}

function Get-FolderTree([string]$Path, [string]$Prefix, [int]$Depth) {
    if ($Depth -gt $MaxDepth) { return }
    # Without -Force, hidden folders are left out. Links are never followed.
    $dirs = @(Get-ChildItem -LiteralPath $Path -Directory | Where-Object {
        $Skip -notcontains $_.Name -and $_.Name -notlike '.*' -and
        -not ($_.Attributes -band [IO.FileAttributes]::ReparsePoint)
    } | Sort-Object Name)
    $h = [string][char]0x2500
    for ($i = 0; $i -lt $dirs.Count; $i++) {
        if ($i -eq $dirs.Count - 1) { $branch = [string][char]0x2514; $next = '   ' }
        else { $branch = [string][char]0x251C; $next = [string][char]0x2502 + '  ' }
        "$Prefix$branch$h $($dirs[$i].Name)"
        Get-FolderTree $dirs[$i].FullName "$Prefix$next" ($Depth + 1)
    }
}

$tree = (@(Split-Path $Root -Leaf) + @(Get-FolderTree $Root '' 1)) -join "`n"

if ($Choice -eq 'tree') {
    [Console]::OutputEncoding = [Text.Encoding]::UTF8
    $tree
    exit 0
}

$installed = @($Agents.Keys | Where-Object { Get-Command $_ -ErrorAction SilentlyContinue })
if ($installed.Count -eq 0) {
    Write-Host "No agent found. Install one of: $($Agents.Keys -join ', '). See README.md."
    exit 1
}

if ($Choice) {
    if ($installed -notcontains $Choice) {
        Write-Host "'$Choice' is not available. Installed: $($installed -join ', ')"
        exit 1
    }
    $agent = $Choice.ToLower()
}
elseif ($installed.Count -eq 1) {
    $agent = $installed[0]
}
else {
    $default = $installed[0]
    if (Test-Path -LiteralPath $StateFile) {
        $last = "$(Get-Content -LiteralPath $StateFile -TotalCount 1)".Trim()
        if ($installed -contains $last) { $default = $last }
    }
    $menu = for ($i = 0; $i -lt $installed.Count; $i++) { "$($i + 1) $($installed[$i])" }
    $agent = $null
    while (-not $agent) {
        $answer = "$(Read-Host "Agent: $($menu -join '  ')   [Enter = $default]")".Trim()
        $number = 0
        if ($answer -eq '') { $agent = $default }
        elseif ($installed -contains $answer) { $agent = $answer.ToLower() }
        elseif ([int]::TryParse($answer, [ref]$number) -and $number -ge 1 -and $number -le $installed.Count) {
            $agent = $installed[$number - 1]
        }
        else { Write-Host 'Type a number or a name from the list.' }
    }
}
if (-not $env:HERMBASE_LOCKED) { Set-Content -LiteralPath $StateFile -Value $agent -Encoding ASCII }

# No double quotes in this text: Windows PowerShell drops them when starting a program.
$message = @"
Session start. If the rules in AGENTS.md in this folder are not already loaded, read that file now and follow it. First check for my own changes and log them, as those rules say. Then ask me which of these is the working folder and wait for my reply. Do not start any other work or read any other files yet.

$tree
"@ -replace "`r", ''

Set-Location -LiteralPath $Root
if (-not $env:HERMBASE_LOCKED) {
    # Run this script again as a program that Windows keeps out of Private, and open the agent there.
    try {
        . "$PSScriptRoot\lock\restricted.ps1"
        $code = Invoke-Restricted $Root "powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" $agent" $Root
    }
    catch {
        # Never fall back to opening it without the lock.
        Write-Host "The agent was not opened, because Private could not be kept locked. $_"
        exit 1
    }
    exit $code
}
$flags = $Agents[$agent]
& $agent @flags $message
exit $LASTEXITCODE
