# ============================================================================
# NillySearch Pro — Windows 10/11 Portable Installer (Zero Admin · HKCU)
# created by Nilly graphics (Sotiris Christos) — https://nillygraphics.com/
# ============================================================================
param([switch]$Silent)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$exePath = Join-Path $root 'NillySearchPro.exe'
$icoPath = Join-Path $root 'NillySearchPro.ico'
$srcPath = Join-Path $root 'desktop\NillySearchPro.cs'

Write-Host ''
Write-Host '  ============================================================' -ForegroundColor Cyan
Write-Host '   NillySearch Pro — Ultra-Fast Instant File Finder' -ForegroundColor White
Write-Host '   created by Nilly graphics (Sotiris Christos)' -ForegroundColor DarkGray
Write-Host '   https://nillygraphics.com/' -ForegroundColor DarkGray
Write-Host '  ============================================================' -ForegroundColor Cyan
Write-Host ''

# 1. Unblock files if extracted from GitHub Portable ZIP
Get-ChildItem -Path $root -Recurse -File -ErrorAction SilentlyContinue | Unblock-File -ErrorAction SilentlyContinue

# 2. Auto-compile NillySearchPro.exe if missing or older than source
$sources=@(Get-ChildItem -LiteralPath (Join-Path $root 'desktop') -Filter '*.cs' -File)
$needBuild = !(Test-Path $exePath) -or (@($sources | Where-Object { $_.LastWriteTimeUtc -gt (Get-Item $exePath).LastWriteTimeUtc }).Count -gt 0)
if ($needBuild) {
    $csc = 'C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe'
    if (-not (Test-Path $csc)) { $csc = 'C:\Windows\Microsoft.NET\Framework\v4.0.30319\csc.exe' }
    if (-not (Test-Path $csc)) { throw 'Δεν βρέθηκε ο .NET Framework 4.x C# compiler (csc.exe).' }
    Write-Host '  [1/2] Μεταγλώττιση NillySearchPro.exe (Native Win32 FindFirstFileExW)...' -ForegroundColor Yellow
    $cscArgs = @(
        '/noconfig', '/nologo', '/target:winexe', '/optimize+', '/utf8output', '/platform:anycpu', "/out:$exePath",
        '/r:System.dll', '/r:System.Core.dll', '/r:System.Drawing.dll', '/r:System.Windows.Forms.dll'
    )
    if (Test-Path $icoPath) { $cscArgs += "/win32icon:$icoPath", "/resource:$icoPath,NillySearchPro.ico" }
    $cscArgs += '/r:System.Security.dll'
    $cscArgs += @(Get-ChildItem -LiteralPath (Join-Path $root 'desktop') -Filter '*.cs' -File | ForEach-Object { $_.FullName })
    & $csc @cscArgs
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path $exePath)) {
        throw "Αποτυχία μεταγλώττισης NillySearchPro.exe (exit $LASTEXITCODE)"
    }
    Write-Host ("        OK -> " + [math]::Round((Get-Item $exePath).Length / 1KB, 1) + " KB") -ForegroundColor Green
} else {
    Write-Host '  [1/2] NillySearchPro.exe έτοιμο.' -ForegroundColor Green
}

# 3. Desktop & Start Menu Shortcuts + HKCU App Registration (Zero Admin!)
Write-Host '  [2/2] Δημιουργία συντομεύσεων (Επιφάνεια Εργασίας & Start Menu)...' -ForegroundColor Yellow
$appKey = 'HKCU:\Software\Classes\Applications\NillySearchPro.exe'
New-Item -Path "$appKey\DefaultIcon" -Force | Out-Null
New-Item -Path "$appKey\shell\open\command" -Force | Out-Null
$iconRef = if (Test-Path $icoPath) { "$icoPath,0" } else { "$exePath,0" }
Set-ItemProperty -Path $appKey -Name 'FriendlyAppName' -Value 'NillySearch Pro'
Set-ItemProperty -Path "$appKey\DefaultIcon" -Name '(Default)' -Value $iconRef
Set-ItemProperty -Path "$appKey\shell\open\command" -Name '(Default)' -Value "`"$exePath`" `"%1`""

$wsh = New-Object -ComObject WScript.Shell
$desktopDir = [Environment]::GetFolderPath('Desktop')
$startMenuDir = Join-Path ([Environment]::GetFolderPath('Programs')) 'Nilly graphics'
New-Item -ItemType Directory -Force -Path $startMenuDir | Out-Null

foreach ($lnkPath in @(
    (Join-Path $desktopDir 'NillySearch Pro.lnk'),
    (Join-Path $startMenuDir 'NillySearch Pro.lnk')
)) {
    $sc = $wsh.CreateShortcut($lnkPath)
    $sc.TargetPath = $exePath
    $sc.WorkingDirectory = $root
    $sc.Description = 'NillySearch Pro — Ultra-Fast File Search | created by Nilly graphics (Sotiris Christos) — https://nillygraphics.com/'
    if (Test-Path $icoPath) { $sc.IconLocation = "$icoPath,0" }
    $sc.Save()
}
Write-Host '        OK -> Έτοιμο το NillySearch Pro!' -ForegroundColor Green
if (-not $Silent) { Start-Process -FilePath $exePath }
