param(
    # Можно явно указать JDK 17–23, например:
    # .\build_dev_mobile_release.ps1 -JdkDir "C:\Android\AndroidStudio\jbr"
    [string]$JdkDir = ""
)

# Сборка релизного APK для Mobile Dev
$EnvName = "dev.mobile"
$Release = $true
# Уникальный монотонно растущий versionCode, чтобы новый APK всегда был
# обновлением предыдущего, а не установкой той же версии.
$buildNumber = [int]([DateTimeOffset]::UtcNow.ToUnixTimeSeconds() - 1700000000)

Write-Host "Начинаю сборку Flutter APK для окружения '$EnvName' (Release)..." -ForegroundColor Cyan

function Get-JavaMajorVersion([string]$JavaExe) {
    $output = & $JavaExe -version 2>&1 | Select-Object -First 1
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
flutter config --jdk-dir="$compatibleJdk" | Out-Null

# Формируем команду сборки
$buildCommand = "flutter build apk --dart-define=env=$EnvName"
if ($Release) {
    $buildCommand += " --release"
}
$buildCommand += " --build-number=$buildNumber"

Write-Host "Выполняемая команда: $buildCommand" -ForegroundColor DarkGray
Invoke-Expression $buildCommand

if ($LASTEXITCODE -eq 0) {
    $projectRoot = (Get-Item $PSScriptRoot).Parent.FullName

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
    Write-Host "Ошибка при сборке! Код выхода: $LASTEXITCODE" -ForegroundColor Red
}
