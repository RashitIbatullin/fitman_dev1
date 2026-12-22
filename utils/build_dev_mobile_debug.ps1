# Сборка дебажного APK для Mobile Dev
$EnvName = "dev.mobile"
$Release = $false
$projectRoot = (Get-Item $PSScriptRoot).Parent.FullName
# Уникальный монотонно растущий versionCode, чтобы debug-APK ставился
# поверх release-сборки, а не блокировался как понижение версии.
$buildNumber = [int]([DateTimeOffset]::UtcNow.ToUnixTimeSeconds() - 1700000000)

Write-Host "Начинаю сборку Flutter APK для окружения '$EnvName' (Debug)..." -ForegroundColor Cyan

Push-Location $projectRoot
try {
    # Формируем команду сборки
    $buildCommand = "flutter build apk"
    if ($Release) {
        $buildCommand += " --release"
    } else {
        $buildCommand += " --debug"
    }
    $buildCommand += " --dart-define=env=$EnvName"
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

        $timestampDate = Get-Date
        $timestamp = $timestampDate.ToString("yyyyMMdd_HHmmss")
        $baseFileName = "app_$EnvName"
        if ($Release) { $baseFileName += "_release" } else { $baseFileName += "_debug" }
        $newFileName = "${baseFileName}_${timestamp}.apk"
        $destinationPath = Join-Path $projectRoot $newFileName
        $counter = 2
        while (Test-Path $destinationPath) {
            $newFileName = "${baseFileName}_${timestamp}_${counter}.apk"
            $destinationPath = Join-Path $projectRoot $newFileName
            $counter++
        }

        Copy-Item -Path $sourcePath -Destination $destinationPath
        # Copy-Item сохраняет дату исходного APK; ставим фактическое время сборки,
        # чтобы файлы разных запусков не выглядели созданными одновременно.
        (Get-Item $destinationPath).LastWriteTime = $timestampDate

        Write-Host ""
        Write-Host "УСПЕХ!" -ForegroundColor Green
        Write-Host "Создан файл: $destinationPath" -ForegroundColor Yellow
        Write-Host "Версия (versionCode): $buildNumber" -ForegroundColor Yellow
        Write-Host "Размер: $([math]::Round((Get-Item $destinationPath).Length/1MB, 2)) MB" -ForegroundColor Cyan
    } else {
        Write-Host "Ошибка при сборке! Код выхода: $buildExitCode" -ForegroundColor Red
    }
}
finally {
    Pop-Location
}
