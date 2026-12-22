param(
    # Можно явно указать JDK 17–23, например:
    # .\build_dev_mobile_release.ps1 -JdkDir "C:\Android\AndroidStudio\jbr"
    [string]$JdkDir = ""
)

# Сборка релизного APK для Mobile Dev
$EnvName = "dev.mobile"
$Release = $true
$projectRoot = (Get-Item $PSScriptRoot).Parent.FullName
# Уникальный монотонно растущий versionCode, чтобы новый APK всегда был
# обновлением предыдущего, а не установкой той же версии.
$buildNumber = [int]([DateTimeOffset]::UtcNow.ToUnixTimeSeconds() - 1700000000)

Write-Host "Начинаю сборку Flutter APK для окружения '$EnvName' (Release)..." -ForegroundColor Cyan

# Native-команды (java, flutter) пишут служебный вывод в stderr. При
# ErrorActionPreference = Stop PowerShell 5.1 превращает такой stderr в
# NativeCommandError и обрывает скрипт, хотя команда завершилась успешно.
# На время вызова native-команд переключаемся на Continue; успех сборки
# определяем по $LASTEXITCODE. Глобальный режим ошибок не меняем.
function Invoke-NativeCommand {
    param([scriptblock]$Command)

    $previousPreference = $ErrorActionPreference
    $nativePreference = Get-Variable -Name PSNativeCommandUseErrorActionPreference -Scope Global -ErrorAction SilentlyContinue
    $previousNativePreference = if ($nativePreference) { $nativePreference.Value } else { $null }
    $ErrorActionPreference = 'Continue'
    if ($nativePreference) {
        Set-Variable -Name PSNativeCommandUseErrorActionPreference -Scope Global -Value $false
    }
    try {
        & $Command
    } finally {
        $ErrorActionPreference = $previousPreference
        if ($nativePreference) {
            Set-Variable -Name PSNativeCommandUseErrorActionPreference -Scope Global -Value $previousNativePreference
        }
    }
}

function Get-JavaMajorVersion([string]$JavaExe) {
    $rawOutput = Invoke-NativeCommand {
        & $JavaExe -version 2>&1 | Select-Object -First 1
    }
    $output = [string]$rawOutput
    if ($output -match 'version "1\.(\d+)') {
        return [int]$matches[1]
    }
    if ($output -match 'version "(\d+)') {
        return [int]$matches[1]
    }
    return 0
}

function Find-CompatibleJdk {
    $candidates = @(
        $JdkDir,
        $env:JAVA_HOME,
        "C:\Android\AndroidStudio\jbr",
        "C:\Program Files\Android\Android Studio\jbr",
        "C:\Program Files\Java\jdk-21",
        "C:\Program Files\Eclipse Adoptium\jdk-21"
    ) | Where-Object { $_ -and (Test-Path (Join-Path $_ "bin\java.exe")) }

    foreach ($candidate in $candidates) {
        $javaExe = Join-Path $candidate "bin\java.exe"
        $major = Get-JavaMajorVersion $javaExe
        if ($major -ge 17 -and $major -le 23) {
            return $candidate
        }
        Write-Host "Пропускаю JDK $major`: $candidate" -ForegroundColor DarkYellow
    }
    return $null
}

$compatibleJdk = Find-CompatibleJdk
if (-not $compatibleJdk) {
    Write-Host "Не найден JDK 17–23. Укажите его параметром -JdkDir." -ForegroundColor Red
    Write-Host "Например: .\build_dev_mobile_release.ps1 -JdkDir `"C:\Android\AndroidStudio\jbr`"" -ForegroundColor Yellow
    exit 1
}

Write-Host "JDK для сборки: $compatibleJdk" -ForegroundColor DarkGray

Push-Location $projectRoot
try {
    Invoke-NativeCommand {
        flutter config --jdk-dir="$compatibleJdk" | Out-Null
    }

    # Формируем команду сборки
    $buildCommand = "flutter build apk --dart-define=env=$EnvName"
    if ($Release) {
        $buildCommand += " --release"
    }
    $buildCommand += " --build-number=$buildNumber"

    Write-Host "Выполняемая команда: $buildCommand" -ForegroundColor DarkGray
    $previousPreference = $ErrorActionPreference
    $nativePreference = Get-Variable -Name PSNativeCommandUseErrorActionPreference -Scope Global -ErrorAction SilentlyContinue
    $previousNativePreference = if ($nativePreference) { $nativePreference.Value } else { $null }
    $ErrorActionPreference = 'Continue'
    if ($nativePreference) {
        Set-Variable -Name PSNativeCommandUseErrorActionPreference -Scope Global -Value $false
    }
    try {
        Invoke-Expression $buildCommand
        $buildExitCode = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $previousPreference
        if ($nativePreference) {
            Set-Variable -Name PSNativeCommandUseErrorActionPreference -Scope Global -Value $previousNativePreference
        }
    }

    if ($buildExitCode -eq 0) {
        $sourceApkFileName = if ($Release) { "app-release.apk" } else { "app-debug.apk" }
        $sourcePath = Join-Path $projectRoot "build\app\outputs\flutter-apk\$sourceApkFileName"

        $timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
        $baseFileName = "app_$EnvName"
        if ($Release) { $baseFileName += "_release" } else { $baseFileName += "_debug" }
        $newFileName = "$baseFileName" + "_$timestamp.apk"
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
