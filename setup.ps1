# Sets up HermBase on a Windows machine: agents, their settings, and the launch command.
# Safe to run again. It never overwrites a HermBase file, and backs up any settings file it changes.
#
# From the HermBase folder:  powershell -ExecutionPolicy Bypass -File HermBot\system\setup.ps1 [claude] [codex]
# From the web:              irm https://raw.githubusercontent.com/mherm011/hermbase-setup/main/setup.ps1 | iex
#
# Optional environment variables:
#   HERMBASE_AGENTS     agents to set up, such as "claude codex" (skips the question)
#   HERMBASE_DIR        where HermBase goes (default: your Documents folder)
#   HERMBASE_NO_LAUNCH  set to 1 to finish without opening an agent
#
# Keep in step with setup.sh. Keep this file ASCII. Do not use "exit": it would close the
# person's terminal when the script is run from the web.

function Install-HermBase([string]$ScriptDir, [string[]]$Requested) {
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

    $repo = 'mherm011/hermbase-setup'   # Where the download comes from.
    $known = 'claude', 'codex'
    $userHome = $env:USERPROFILE
    $problems = New-Object System.Collections.ArrayList

    function Write-Step([string]$Text) { Write-Host "  $Text" }
    function Add-Problem([string]$Text) { [void]$problems.Add($Text); Write-Host "  ! $Text" -ForegroundColor Yellow }
    function Test-Tool([string]$Name) { [bool](Get-Command $Name -ErrorAction SilentlyContinue) }

    # Picks up PATH changes made by installers, so nothing needs a new terminal.
    function Update-SessionPath {
        $parts = @($env:Path -split ';')
        foreach ($scope in 'Machine', 'User') { $parts += "$([Environment]::GetEnvironmentVariable('Path', $scope))" -split ';' }
        $env:Path = ($parts | Where-Object { $_ } | Select-Object -Unique) -join ';'
    }

    function Save-Text([string]$Path, [string]$Text) {
        New-Item -ItemType Directory -Force (Split-Path $Path) | Out-Null
        if (Test-Path -LiteralPath $Path) {
            $backup = "$Path.backup-$(Get-Date -Format yyyyMMdd-HHmmss)"
            Copy-Item -LiteralPath $Path $backup
            Write-Step "Backed up the old file to $backup"
        }
        [IO.File]::WriteAllText($Path, $Text, (New-Object Text.UTF8Encoding $false))
        Write-Step "Wrote $Path"
    }

    # Returns the named child object, adding it if missing.
    function Get-Child($Object, [string]$Name) {
        $property = $Object.PSObject.Properties[$Name]
        if (-not $property) {
            $Object | Add-Member NoteProperty $Name ([pscustomobject]@{})
        }
        elseif ($property.Value -isnot [Management.Automation.PSCustomObject]) { throw "'$Name' is not an object" }
        return $Object.$Name
    }

    # Runs $Change on the parsed file. $Change returns $true if it changed something.
    function Merge-Json([string]$Path, [scriptblock]$Change) {
        try {
            $data = [pscustomobject]@{}
            if (Test-Path -LiteralPath $Path) {
                $text = [IO.File]::ReadAllText($Path)
                if ($text.Trim()) { $data = $text | ConvertFrom-Json }
            }
            if (& $Change $data) { Save-Text $Path ($data | ConvertTo-Json -Depth 50) }
            else { Write-Step "$Path is already set" }
        }
        catch { Add-Problem "Could not merge $Path, so it was left alone ($($_.Exception.Message)). Add the settings by hand from README.md." }
    }

    # --- Which agents
    $wanted = @("$Requested" -split '[\s,]+' | Where-Object { $_ })
    if (-not $wanted -and $env:HERMBASE_AGENTS) { $wanted = @($env:HERMBASE_AGENTS -split '[\s,]+' | Where-Object { $_ }) }
    while ($true) {
        if (-not $wanted) {
            Write-Host 'Which agents do you want?  1 claude  2 codex'
            $wanted = @((Read-Host 'Numbers or names, separated by spaces') -split '[\s,]+' | Where-Object { $_ })
        }
        $wanted = @($wanted | ForEach-Object { if ($_ -match '^[1-2]$') { $known[[int]$_ - 1] } else { $_.ToLower() } } | Select-Object -Unique)
        $bad = @($wanted | Where-Object { $known -notcontains $_ })
        if ($wanted -and -not $bad) { break }
        if ($bad) { Write-Host "Not an option: $($bad -join ', ')" }
        if ($Requested -or $env:HERMBASE_AGENTS) { throw "Choose from: $($known -join ', ')" }
        $wanted = @()
    }

    # --- HermBase folder
    Write-Host "`nHermBase folder"
    if ($env:HERMBASE_DIR) { $root = $env:HERMBASE_DIR }
    elseif ($ScriptDir -like '*\HermBot\system') { $root = Split-Path (Split-Path $ScriptDir) }
    else { $root = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'HermBase' }

    $system = "$root\HermBot\system"
    if ((Test-Path -LiteralPath "$root\AGENTS.md") -and (Test-Path -LiteralPath "$system\launch.ps1")) {
        Write-Step "Using $root"
    }
    else {
        $archive = "https://github.com/$repo/archive/refs/heads/main.zip"
        $temp = Join-Path ([IO.Path]::GetTempPath()) "hermbase-$([guid]::NewGuid().ToString('N'))"
        New-Item -ItemType Directory $temp | Out-Null
        try {
            Invoke-WebRequest -UseBasicParsing $archive -OutFile "$temp\hermbase.zip"
            Expand-Archive "$temp\hermbase.zip" "$temp\files"
            $source = @(Get-ChildItem "$temp\files" -Directory)[0].FullName
            foreach ($file in Get-ChildItem $source -Recurse -File -Force) {
                # The download is flat. These two go at the top of HermBase, the rest in HermBot\system.
                $name = $file.FullName.Substring($source.Length + 1)
                $target = Join-Path $(if ('AGENTS.md', 'README.md' -contains $name) { $root } else { $system }) $name
                if (Test-Path -LiteralPath $target) { continue }
                New-Item -ItemType Directory -Force (Split-Path $target) | Out-Null
                Copy-Item -LiteralPath $file.FullName $target
            }
        }
        finally { Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue }
        Write-Step "Downloaded to $root"
    }
    foreach ($folder in 'Public\notebook', 'Public\projects', 'Private') {
        if (-not (Test-Path -LiteralPath "$root\$folder")) { New-Item -ItemType Directory "$root\$folder" | Out-Null }
    }
    $root = (Get-Item -LiteralPath $root).FullName.TrimEnd('\')
    $system = "$root\HermBot\system"

    # Settings use ~ when HermBase is under the home folder, as README.md does.
    if ($root.StartsWith("$userHome\", [StringComparison]::OrdinalIgnoreCase)) {
        $rootPath = '~/' + $root.Substring($userHome.Length + 1).Replace('\', '/')
        $claudePath = $rootPath
    }
    else {
        $rootPath = $root.Replace('\', '/')
        $claudePath = '//' + $rootPath.Substring(0, 1).ToLower() + $rootPath.Substring(2)
    }

    # --- Settings come before installs, while a new machine has no files to merge with
    if ($wanted -contains 'claude') {
        Write-Host "`nClaude Code settings"
        Merge-Json "$userHome\.claude\settings.json" {
            param($data)
            $changed = $false
            $permissions = Get-Child $data 'permissions'
            $deny = @(if ($permissions.PSObject.Properties['deny']) { $permissions.deny })
            $rules = "Read($claudePath/Private)", "Read($claudePath/Private/**)", "Edit($claudePath/Private)", "Edit($claudePath/Private/**)"
            $missing = @($rules | Where-Object { $deny -notcontains $_ })
            if ($missing) {
                $permissions | Add-Member NoteProperty 'deny' @($deny + $missing) -Force
                $changed = $true
            }
            $plugins = Get-Child $data 'pluginConfigs'
            $options = Get-Child (Get-Child $plugins 'cc-plugin-agents-md@builtin') 'options'
            $current = $options.PSObject.Properties['instructionFiles']
            if (-not $current -or $current.Value -ne 'claude-md-or-agents-md') {
                $options | Add-Member NoteProperty 'instructionFiles' 'claude-md-or-agents-md' -Force
                $changed = $true
            }
            $changed
        }
    }

    if ($wanted -contains 'codex') {
        Write-Host "`nCodex settings"
        $path = "$userHome\.codex\config.toml"
        $old = ''
        if (Test-Path -LiteralPath $path) { $old = [IO.File]::ReadAllText($path) }
        $top = "project_doc_fallback_filenames = []`ndefault_permissions = `"hermbase`"`n"
        $tables = "[permissions.hermbase]`ndescription = `"Workspace access, with HermBase/Private closed`"`nextends = `":workspace`"`n`n[permissions.hermbase.filesystem]`n`"$rootPath/Private`" = `"deny`"`n"
        if ($old -match '(?m)^\s*default_permissions\s*=\s*"hermbase"' -and $old.Contains("`"$rootPath/Private`" = `"deny`"")) { Write-Step "$path is already set" }
        elseif ($old -match '(?m)^\s*(project_doc_fallback_filenames|default_permissions|sandbox_mode)\s*=|^\s*\[permissions') {
            Add-Problem "$path already has permission settings, so it was left alone. Add the Codex settings by hand from README.md."
        }
        elseif ($old.Trim()) { Save-Text $path "$top`n$($old.Trim())`n`n$tables" }
        else { Save-Text $path "$top`n$tables" }
    }

    # --- Install agents. Each installer runs in its own process, so it cannot end this script.
    foreach ($agent in $wanted) {
        Write-Host "`nInstall $agent"
        if (Test-Tool $agent) { Write-Step 'Already installed'; continue }
        try {
            $url = @{ claude = 'https://claude.ai/install.ps1'; codex = 'https://chatgpt.com/codex/install.ps1' }[$agent]
            powershell -NoProfile -ExecutionPolicy Bypass -Command "irm $url | iex" | Out-Host
            Update-SessionPath
            # Claude Code installs here but does not always add the folder to PATH.
            $localBin = "$userHome\.local\bin"
            if (-not (Test-Tool $agent) -and (Test-Path -LiteralPath "$localBin\$agent.exe")) {
                $key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment', $true)
                $userPath = "$($key.GetValue('Path', '', 'DoNotExpandEnvironmentNames'))".TrimEnd(';')
                $key.SetValue('Path', "$userPath;$localBin".TrimStart(';'), 'ExpandString')
                $key.Close()
                # Setting any variable this way tells Windows that PATH changed.
                [Environment]::SetEnvironmentVariable('HERMBASE_PATH_REFRESH', $null, 'User')
                $env:Path += ";$localBin"
                Write-Step "Added $localBin to your PATH"
            }
            if (Test-Tool $agent) { Write-Step 'Installed' }
            else { throw "the '$agent' command was not found afterward" }
        }
        catch { Add-Problem "$agent did not install: $($_.Exception.Message). See README.md, then run setup again." }
    }

    # --- launch command
    Write-Host "`nlaunch command"
    $bin = "$env:LOCALAPPDATA\Microsoft\WindowsApps"
    $shimRoot = $root
    if ($root.StartsWith("$userHome\", [StringComparison]::OrdinalIgnoreCase)) { $shimRoot = '%USERPROFILE%' + $root.Substring($userHome.Length) }
    New-Item -ItemType Directory -Force $bin | Out-Null
    Set-Content "$bin\launch.cmd" -Encoding ASCII -Value @(
        '@echo off'
        "powershell -NoProfile -ExecutionPolicy Bypass -File `"$shimRoot\HermBot\system\launch.ps1`" %*"
    )
    Write-Step 'Ready. Type launch in any new terminal.'
    Write-Step 'To lock Private, run lock-private.cmd in HermBot\system\lock. See README.md.'

    # --- HermBase.exe, which opens the app
    Write-Host "`nHermBase.exe"
    try {
        & "$system\opener\build.ps1" | Out-Host
        Write-Step "Built $root\HermBase.exe"
    }
    catch { Add-Problem "HermBase.exe was not built: $($_.Exception.Message)" }

    Write-Host ''
    if ($problems.Count) {
        Write-Host 'Finished, but these need attention:' -ForegroundColor Yellow
        $problems | ForEach-Object { Write-Host "  - $_" }
    }
    else { Write-Host 'HermBase is ready. An agent asks you to sign in the first time it opens.' -ForegroundColor Green }

    $ready = @($wanted | Where-Object { Test-Tool $_ })
    if ($ready -and $env:HERMBASE_NO_LAUNCH -ne '1') {
        $pick = @(if ($wanted.Count -eq 1) { $ready[0] })
        powershell -NoProfile -ExecutionPolicy Bypass -File "$system\launch.ps1" @pick
    }
}

try { Install-HermBase $PSScriptRoot $args }
catch { Write-Host "Setup stopped: $($_.Exception.Message)" -ForegroundColor Red }
