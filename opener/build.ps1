# Builds HermBase.exe at the top of HermBase. Windows only. Run it again after changing HermBase.cs.
$ErrorActionPreference = 'Stop'
$root = Split-Path (Split-Path (Split-Path $PSScriptRoot))
$compiler = "$env:windir\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if (-not (Test-Path -LiteralPath $compiler)) { $compiler = "$env:windir\Microsoft.NET\Framework\v4.0.30319\csc.exe" }
& $compiler /nologo /target:winexe /optimize /codepage:65001 /reference:System.Windows.Forms.dll /reference:System.Drawing.dll "/win32icon:$PSScriptRoot\HermBase.ico" "/out:$root\HermBase.exe" "$PSScriptRoot\HermBase.cs"
if ($LASTEXITCODE) { throw 'HermBase.exe could not be built.' }
