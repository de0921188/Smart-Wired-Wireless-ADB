param([string]$SdkRoot = "$env:LOCALAPPDATA/Android/Sdk")
$compiler = Get-ChildItem "$SdkRoot/ndk/*/toolchains/llvm/prebuilt/windows-x86_64/bin/aarch64-linux-android30-clang.cmd" | Sort-Object FullName -Descending | Select-Object -First 1
if (!$compiler) { throw 'Install Android NDK' }
$root=Split-Path -Parent $PSScriptRoot
& $compiler.FullName -Os -Wall -Werror -s "$root/shortcut/wake.c" -o "$root/module/lib/wake"
if ($LASTEXITCODE) {throw 'alarm build failed'}
