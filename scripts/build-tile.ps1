param([string]$SdkRoot="$env:LOCALAPPDATA/Android/Sdk")
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$tools="$SdkRoot/build-tools/36.0.0"
$jar="$SdkRoot/platforms/android-36/android.jar"
$job="smart-adb-tile-"+[guid]::NewGuid().ToString('N')
try {
    if (!(Test-Path 'T:/GPT-Temp')) {throw 'No RAM disk'}
    $dir=(New-Item -ItemType Directory "T:/GPT-Temp/$job").FullName
} catch {
    Write-Host 'Using project work/ for temporary build files.'
    $dir=(New-Item -ItemType Directory "$root/work/$job").FullName
}
function Invoke-BuildStep($exe) { & $exe @args; if($LASTEXITCODE){throw "$exe failed"} }
Invoke-BuildStep javac --release 8 -classpath $jar -d $dir "$root/tile/WirelessTile.java"
Invoke-BuildStep "$tools/d8.bat" --lib $jar --min-api 30 --output $dir "$dir/org/qingcode/smartadb/tile/WirelessTile.class"
Invoke-BuildStep "$tools/aapt2.exe" link -I $jar --manifest "$root/tile/AndroidManifest.xml" -o "$dir/tile.apk"
Invoke-BuildStep jar uf "$dir/tile.apk" -C $dir classes.dex
Invoke-BuildStep "$tools/zipalign.exe" 4 "$dir/tile.apk" "$dir/aligned.apk"
$apk="$root/Smart-ADB-Tile-dev.apk"
Invoke-BuildStep "$tools/apksigner.bat" sign --ks "$HOME/.android/debug.keystore" --ks-key-alias androiddebugkey --ks-pass pass:android --key-pass pass:android --out $apk "$dir/aligned.apk"
Invoke-BuildStep "$tools/apksigner.bat" verify $apk
