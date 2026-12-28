# Lists file changes that are not committed yet, in HermBase and every project, with the time each was made.
# Changes nothing. Agents run it when a session starts, to log the person's own changes.
#
# Prints: date|time|folder|branch|change|file. A ~ before the time means about: a deleted file has no time
# of its own, so its folder's is used. "no repo" means a project without a repository.
#
# Keep in step with changes.sh. Keep this file ASCII: Windows PowerShell misreads other characters.
$root = Split-Path (Split-Path $PSScriptRoot)
try { [Console]::OutputEncoding = New-Object Text.UTF8Encoding $false } catch {}

function Get-Time($Path) {
    $about = ''
    while (-not (Test-Path -LiteralPath $Path)) { $Path = Split-Path $Path; $about = '~' }
    $item = Get-Item -LiteralPath $Path -Force
    $time = $item.LastWriteTime
    # A file copied here keeps its old saved time, but was created when it was copied.
    if (-not $about -and $item.CreationTime -gt $time) { $time = $item.CreationTime }
    $time.ToString('yyyy-MM-dd') + '|' + $about + $time.ToString('HH:mm')
}

function Show-Changes($Path, $Name) {
    $branch = git -C $Path branch --show-current
    foreach ($line in git -C $Path --no-optional-locks -c core.quotepath=off status --porcelain --no-renames --untracked-files=all) {
        $file = $line.Substring(3).Trim('"')
        $kind = if ($line.StartsWith('??')) { 'new' } elseif ($line.Substring(0, 2) -match 'D') { 'deleted' } else { 'edited' }
        "$(Get-Time (Join-Path $Path $file))|$Name|$branch|$kind|$file"
    }
}

Show-Changes $root 'HermBase'
$projects = "$root\Public\projects"
foreach ($folder in Get-ChildItem -LiteralPath $projects -Directory) {
    # Folders that HermBase's repository leaves out are projects. The others group projects.
    git -C $root check-ignore -q "Public/projects/$($folder.Name)/"
    $found = if ($LASTEXITCODE -eq 0) { $folder } else { Get-ChildItem -LiteralPath $folder.FullName -Directory }
    foreach ($project in $found) {
        $name = $project.FullName.Substring($projects.Length + 1).Replace('\', '/')
        if (Test-Path -LiteralPath "$($project.FullName)\.git") { Show-Changes $project.FullName $name }
        else { "$(Get-Time $project.FullName)|$name||no repo|" }
    }
}
exit 0
