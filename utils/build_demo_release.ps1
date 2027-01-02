# Сборка релизного APK для Demo-стенда
$EnvName = "demo"
$Release = $true
$projectRoot = (Get-Item $PSScriptRoot).Parent.FullName
$buildNumber = [int]([DateTimeOffset]::UtcNow.ToUnixTimeSeconds() - 1700000000)

Write-Host "Начинаю сборку Flutter APK для окружения '$EnvName' (Release)..." -ForegroundColor Cyan

Push-Location $projectRoot
try {
    # Формируем команду сборки
    $buildCommand = "flutter build apk --dart-define=env=$EnvName"
    if ($Release) {
        $buildCommand += " --release"
    }
    $buildCommand += " --build-number=$buildNumber"

    Write-Host "Выполняемая команда: $buildCommand" -ForegroundColor DarkGray
    # flutter пишет служебный вывод в stderr; при ErrorActionPreference=Stop
    # PowerShell превращает его в NativeCommandError. На время сборки
    # переключаемся на Continue, успех определяем по коду возврата.
    $previousPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        Invoke-Expression $buildCommand
        $buildExitCode = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $previousPreference
    }

    if ($buildExitCode -eq 0) {
        $sourceApkFileName = if ($Release) { "app-release.apk" } else { "app-debug.apk" }
        $sourcePath = Join-Path $projectRoot "build\app\outputs\flutter-apk\$sourceApkFileName"

        $timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
        $newFileName = "app_$EnvName"
        if ($Release) { $newFileName += "_release" } else { $newFileName += "_debug" }
        $newFileName += "_$timestamp.apk"
        $destinationPath = Join-Path $projectRoot $newFileName

        Copy-Item -Path $sourcePath -Destination $destinationPath

        Write-Host ""
        Write-Host "УСПЕХ!" -ForegroundColor Green
        Write-Host "Создан файл: $destinationPath" -ForegroundColor Yellow
        Write-Host "Версия (versionCode): $buildNumber" -ForegroundColor Yellow
        Write-Host "Размер: $([math]::Round((Get-Item $destinationPath).Length/1MB, 2)) MB" -ForegroundColor Cyan
    } else {
        Write-Host "Ошибка при сборке! Код выхода: $buildExitCode" -ForegroundColor Red
    }
} finally {
    Pop-Location
}
