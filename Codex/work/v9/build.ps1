$ErrorActionPreference="Stop"
$godot="D:/Godot/Godot_v4.3-stable_win64.exe/Godot_v4.3-stable_win64_console.exe"
$prev=$env:APPDATA
Push-Location "$PSScriptRoot/../.."
try{
  $env:APPDATA="$PWD/local/qa6"
  $template="$env:APPDATA/Godot/export_templates/4.3.stable"
  $null=New-Item -ItemType Directory -Path $template -Force
  foreach($name in "windows_release_x86_64.exe","android_debug.apk","android_release.apk"){
    if(!(Test-Path -LiteralPath "$template/$name")){
      $null=New-Item -ItemType HardLink -Path "$template/$name" -Target "$PWD/work/$name"
    }
  }
  $key=(Resolve-Path -LiteralPath "local/signing/debug.keystore").Path.Replace("\","/")
  $prefs=@('[gd_resource type="EditorSettings" format=3]','','[resource]','export/android/java_sdk_path = "C:/Program Files/Eclipse Adoptium/jdk-17.0.19.10-hotspot"','export/android/android_sdk_path = "D:/AndroidSDK"',('export/android/debug_keystore = "'+$key+'"'))
  [IO.File]::WriteAllLines("$env:APPDATA/Godot/editor_settings-4.3.tres",$prefs,[Text.UTF8Encoding]::new($false))
  & $godot --headless --path outputs/Eclipse --export-release "Windows Desktop" ../EclipseAtelier.exe > work/v9/win.log 2>&1
  if($LASTEXITCODE){throw "Windows export error"}
  & $godot --headless --path outputs/Eclipse --export-debug "Android" ../EclipseAtelier.apk >work/v9/apk.log 2>&1
  if($LASTEXITCODE){throw "Android export error"}
  $sign="D:/AndroidSDK/build-tools/34.0.0/apksigner.bat"
  $a=& $sign verify --print-certs outputs/EclipseAtelier.apk
  if($LASTEXITCODE){throw "APK verification failed"}
  $b=& $sign verify --print-certs outputs/DuskAtelier.apk
  if(($a -join "") -ne ($b -join "")){throw "Different playtest signatures"}
  "APK signature verified against 0.5"
  if(Test-Path -LiteralPath outputs/EclipseAtelier.apk.idsig){Move-Item -LiteralPath outputs/EclipseAtelier.apk.idsig -Destination work/v9/EclipseAtelier.apk.idsig -Force}
  python work/v9/pack.py
  Get-ChildItem outputs/EclipseAtelier* |Format-Table Name,Length
}finally{
  $env:APPDATA=$prev
  Pop-Location
}
