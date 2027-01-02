# Сборка релизной веб-версии для Demo-стенда
$EnvName = "demo"
$projectRoot = (Get-Item $PSScriptRoot).Parent.FullName

Write-Host "Начинаю сборку Flutter Web для окружения '$EnvName' (Release)..." -ForegroundColor Cyan

Push-Location $projectRoot
try {
    $buildCommand = "flutter build web --release --dart-define=env=$EnvName"
    Write-Host "Выполняемая команда: $buildCommand" -ForegroundColor DarkGray

    $previousPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        Invoke-Expression $buildCommand
        $buildExitCode = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $previousPreference
    }

    if ($buildExitCode -eq 0) {
        Write-Host ""
        Write-Host "УСПЕХ!" -ForegroundColor Green
        Write-Host "Сборка находится в: $(Join-Path $projectRoot 'build\web')" -ForegroundColor Yellow
    } else {
        Write-Host "Ошибка при сборке! Код выхода: $buildExitCode" -ForegroundColor Red
        exit $buildExitCode
    }
} finally {
    Pop-Location
}
