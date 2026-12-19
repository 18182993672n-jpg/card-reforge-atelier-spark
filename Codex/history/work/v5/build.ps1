$ErrorActionPreference="Stop"
$godot="D:/Godot/Godot_v4.3-stable_win64.exe/Godot_v4.3-stable_win64_console.exe"
$prev=$env:APPDATA
$env:APPDATA="$PWD/work/build"
$templates="$env:APPDATA/Godot/export_templates/4.3.stable"
New-Item -ItemType Directory -Path $templates,"$env:APPDATA/Godot/keystores" -Force |Out-Null
foreach($t in "windows_release_x86_64.exe","android_debug.apk","android_release.apk"){
 if(!(Test-Path "$templates/$t")){Copy-Item "work/$t" $templates}
}
@("[gd_resource type=`"EditorSettings`" format=3]","","[resource]",'export/android/java_sdk_path = "C:/Program Files/Eclipse Adoptium/jdk-17.0.19.10-hotspot"','export/android/android_sdk_path = "D:/AndroidSDK"') | Set-Content "$env:APPDATA/Godot/editor_settings-4.3.tres"
& $godot --headless --path outputs/Dusk --import >work/build_import.log 2>&1
& $godot --headless --path outputs/Dusk --export-release "Windows Desktop" ../DuskAtelier.exe >work/win.log 2>&1
& $godot --headless --path outputs/Dusk --export-debug "Android" ../DuskAtelier.apk >work/apk.log 2>&1
$env:APPDATA=$prev
Get-ChildItem outputs|Format-Table Name,Length
Get-Content work/apk.log -Tail 10
