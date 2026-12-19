param(
    [ValidateSet("windows", "android", "all")]
    [string]$Target = "windows",
    [switch]$SkipTests
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$gameDir = Join-Path $root "game"
$godotConsole = "D:\Godot\Godot_v4.3-stable_win64.exe\Godot_v4.3-stable_win64_console.exe"
$templatesDir = Join-Path $env:APPDATA "Godot\export_templates\4.3.stable"

Write-Host "=== 卡牌词条重铸大师 Release Build Pipeline ===" -ForegroundColor Yellow

if (-not (Test-Path -LiteralPath $godotConsole)) {
    Write-Error "未找到 Godot 4.3 Console: $godotConsole"
}

if (-not $SkipTests) {
    Write-Host "[1/3] 校验数据表..." -ForegroundColor Cyan
    & python (Join-Path $root "tools\validate_data.py")
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

    Write-Host "[2/3] 运行 Godot 4.3 无头资源导入与全量回归测试..." -ForegroundColor Cyan
    & $godotConsole --headless --path $gameDir --import --quit
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    & $godotConsole --headless --path $gameDir --script "res://tests/run_tests.gd"
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

if (-not (Test-Path -LiteralPath $templatesDir)) {
    Write-Host ""
    Write-Host "[提示] 尚未检测到 Godot 4.3.stable 官方导出模板目录：" -ForegroundColor Yellow
    Write-Host "       $templatesDir" -ForegroundColor Gray
    Write-Host "一步安装方式（任选其一）：" -ForegroundColor Cyan
    Write-Host "  1) 打开 Godot 4.3 编辑器 -> 顶部菜单 [编辑器] -> [管理导出模板] -> 点击 [下载并安装]"
    Write-Host "  2) 手动下载官方模板包并解压到上述目录："
    Write-Host "     https://github.com/godotengine/godot/releases/download/4.3-stable/Godot_v4.3-stable_export_templates.tpz"
    Write-Host "     (Android APK 导出额外需在 Godot 编辑器设置中配置 Android SDK 与 debug.keystore)"
    exit 2
}

Write-Host "[3/3] 执行目标构建 ($Target)..." -ForegroundColor Cyan

if ($Target -eq "windows" -or $Target -eq "all") {
    $winOutDir = Join-Path $root "build\windows"
    New-Item -ItemType Directory -Force -Path $winOutDir | Out-Null
    $winExe = Join-Path $winOutDir "CardAffixMaster.exe"
    Write-Host "-> 导出 Windows Desktop: $winExe" -ForegroundColor Green
    & $godotConsole --headless --path $gameDir --export-release "Windows Desktop" $winExe
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    Write-Host "PASS: Windows 构建完成 -> $winExe" -ForegroundColor Green
}

if ($Target -eq "android" -or $Target -eq "all") {
    $andOutDir = Join-Path $root "build\android"
    New-Item -ItemType Directory -Force -Path $andOutDir | Out-Null
    $andApk = Join-Path $andOutDir "CardAffixMaster.apk"
    Write-Host "-> 导出 Android APK (TapTap): $andApk" -ForegroundColor Green
    & $godotConsole --headless --path $gameDir --export-release "Android" $andApk
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    Write-Host "PASS: Android APK 构建完成 -> $andApk" -ForegroundColor Green
}
