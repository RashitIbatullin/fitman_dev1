# Сборка релизной веб-версии для Demo-стенда.
# Примеры:
#   .\utils\build_demo_web.ps1
#   .\utils\build_demo_web.ps1 -BaseHref /demo/1/ -BaseUrl https://fitsintez.ru/demo/1
param(
    [Parameter(Mandatory = $false)]
    [string]$BaseHref = '/',

    # Если задан, временно меняет BASE_URL в frontend\.env.demo на время сборки.
    [Parameter(Mandatory = $false)]
    [string]$BaseUrl = '',

    # Каталог, куда скопировать готовую сборку (например, для загрузки на сервер).
    [Parameter(Mandatory = $false)]
    [string]$OutputDir = ''
)

$EnvName = 'demo'
$projectRoot = (Get-Item $PSScriptRoot).Parent.FullName
$envPath = Join-Path $projectRoot 'frontend\.env.demo'
$originalEnv = $null
$utf8 = New-Object System.Text.UTF8Encoding($false)

Write-Host "Начинаю сборку Flutter Web для окружения '$EnvName' (Release)..." -ForegroundColor Cyan

try {
    if ($BaseUrl) {
        if (-not (Test-Path $envPath)) {
            throw "Не найден env-файл: $envPath"
        }
        $originalEnv = [System.IO.File]::ReadAllText($envPath)
        $lines = $originalEnv -split "`r?`n"
        $replaced = $false
        $newLines = foreach ($line in $lines) {
            if ($line -match '^\s*BASE_URL\s*=') {
                "BASE_URL=$BaseUrl"
                $replaced = $true
            } else {
                $line
            }
        }
        if (-not $replaced) {
            $newLines = @($newLines) + "BASE_URL=$BaseUrl"
        }
        [System.IO.File]::WriteAllText(
            $envPath,
            (($newLines -join "`n").TrimEnd() + "`n"),
            $utf8
        )
    }

    Push-Location $projectRoot
    try {
        $flutterArgs = @(
            'build', 'web', '--release',
            "--dart-define=env=$EnvName",
            "--base-href=$BaseHref"
        )
        Write-Host "Выполняемая команда: flutter $($flutterArgs -join ' ')" -ForegroundColor DarkGray

        $previousPreference = $ErrorActionPreference
        $ErrorActionPreference = 'Continue'
        try {
            & flutter @flutterArgs
            $buildExitCode = $LASTEXITCODE
        } finally {
            $ErrorActionPreference = $previousPreference
        }

        if ($buildExitCode -ne 0) {
            Write-Host "Ошибка при сборке! Код выхода: $buildExitCode" -ForegroundColor Red
            exit $buildExitCode
        }

        $builtPath = Join-Path $projectRoot 'build\web'
        if ($OutputDir) {
            $target = if ([System.IO.Path]::IsPathRooted($OutputDir)) {
                $OutputDir
            } else {
                Join-Path $projectRoot $OutputDir
            }
            if (Test-Path $target) {
                Remove-Item -Recurse -Force $target
            }
            Copy-Item -Recurse -Force $builtPath $target
            Write-Host "Сборка скопирована в: $target" -ForegroundColor Yellow
        }

        Write-Host ""
        Write-Host "УСПЕХ!" -ForegroundColor Green
        Write-Host "Сборка находится в: $builtPath" -ForegroundColor Yellow
    } finally {
        Pop-Location
    }
} finally {
    if ($null -ne $originalEnv) {
        [System.IO.File]::WriteAllText($envPath, $originalEnv, $utf8)
    }
}
