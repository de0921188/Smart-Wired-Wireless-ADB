param([string]$SdkRoot = $env:ANDROID_HOME)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (-not $SdkRoot) { $SdkRoot = "$env:LOCALAPPDATA/Android/Sdk" }
$androidJar = Join-Path $SdkRoot 'platforms/android-36/android.jar'
$d8 = Join-Path $SdkRoot 'build-tools/36.0.0/d8.bat'
if (-not (Test-Path -LiteralPath $androidJar) -or -not (Test-Path -LiteralPath $d8)) {
    throw 'Install Android SDK Platform 36 and Build-Tools 36.0.0, or pass -SdkRoot.'
}
$build = $null
try {
    if (Test-Path -LiteralPath 'T:/GPT-Temp') {
        $build = Join-Path 'T:/GPT-Temp' ('smart-adb-shortcut-' + [guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $build -ErrorAction Stop | Out-Null
    }
} catch { $build = $null }
if (-not $build) {
    $build = Join-Path $root ('work/shortcut-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $build -Force | Out-Null
    Write-Host 'Using project work/ for temporary build files.'
}
$classes = Join-Path $build 'classes'
$dex = Join-Path $build 'dex'
New-Item -ItemType Directory -Path $classes,$dex -Force | Out-Null
& javac --release 8 -classpath $androidJar -d $classes (Join-Path $root 'shortcut/ShortcutInstaller.java')
if ($LASTEXITCODE -ne 0) { throw 'javac failed' }
& $d8 --lib $androidJar --min-api 30 --output $dex (Join-Path $classes 'org/qingcode/smartadb/ShortcutInstaller.class')
if ($LASTEXITCODE -ne 0) { throw 'd8 failed' }
$destination = Join-Path $root 'module/lib/shortcut.dex'
New-Item -ItemType Directory -Path (Split-Path -Parent $destination) -Force | Out-Null
Copy-Item -LiteralPath (Join-Path $dex 'classes.dex') -Destination $destination -Force
Get-FileHash -LiteralPath $destination -Algorithm SHA256
