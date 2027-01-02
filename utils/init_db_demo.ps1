# init_db_demo.ps1 - Инициализация DEMO-базы ФитСинтез (Windows PowerShell)
# Использование:
#   .\utils\init_db_demo.ps1
#   .\utils\init_db_demo.ps1 -Mode demo
#   .\utils\init_db_demo.ps1 -WithScheduleDemo
#       (дополнительно заполнит расписание и занятия для проверки
#        восстановления после снятия закрытий центра/помещения)

param(
    [Parameter(Mandatory=$false)]
    [ValidateSet('demo', 'medium')]
    [string]$Mode = 'medium',

    # Пересоздать схему без демо-данных.
    [switch]$SkipSeed,

    # Дополнительно заполнить расписание и занятия центра демо-набором
    # для проверки восстановления занятий после снятия закрытий.
    [switch]$WithScheduleDemo
)

# --- Начало изменений ---
# Определяем корень проекта относительно расположения скрипта
$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
Write-Host "Корень проекта определен как: $ProjectRoot" -ForegroundColor DarkGray
# --- Конец изменений ---


Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Инициализация DEMO базы данных ФитСинтез" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Загрузка переменных окружения из backend\.env.demo
Write-Host "Загрузка настроек из backend\.env.demo..." -ForegroundColor Yellow
$envFile = Join-Path $ProjectRoot "backend\.env.demo"
if (Test-Path $envFile) {
    Get-Content $envFile | ForEach-Object {
        $line = $_.Trim()
        if ($line -and !$line.StartsWith("#")) {
            $parts = $line.Split("=", 2)
            if ($parts.Length -eq 2) {
                $key = $parts[0].Trim()
                $value = $parts[1].Trim()
                if (($value.StartsWith('"') -and $value.EndsWith('"')) -or ($value.StartsWith("'") -and $value.EndsWith("'"))) {
                    $value = $value.Substring(1, $value.Length - 2)
                }
                [System.Environment]::SetEnvironmentVariable($key, $value, "Process")
            }
        }
    }
    Write-Host "✓ Настройки для DEMO окружения загружены." -ForegroundColor Green
} else {
    Write-Host "✗ Ошибка: Файл окружения '$envFile' не найден!" -ForegroundColor Red
    Write-Host "Убедитесь, что структура проекта корректна." -ForegroundColor Yellow
    exit 1
}
Write-Host ""

# Настройки подключения
$DB_HOST = if ($env:DB_HOST) { $env:DB_HOST } else { "localhost" }
$DB_PORT = if ($env:DB_PORT) { $env:DB_PORT } else { "5432" }
$DB_NAME = if ($env:DB_NAME) { $env:DB_NAME } else { "fitman_demo" }
$DB_USER = if ($env:DB_USER) { $env:DB_USER } else { "postgres" }
$DB_PASSWORD = if ($env:DB_PASS) { $env:DB_PASS } elseif ($env:DB_PASSWORD) { $env:DB_PASSWORD } else { "postgres" }

# Dart-команды должны читать backend\.env.demo, а не .env.dev.
$env:DART_ENV = 'demo'

# Запускает psql и возвращает вывод и код возврата.
#
# psql пишет NOTICE (например, «table ... does not exist, skipping») в stderr.
# При ErrorActionPreference=Stop PowerShell превращает такой stderr в
# NativeCommandError и обрывает скрипт, хотя psql завершился успешно.
# Поэтому ровно на время вызова psql переключаемся на Continue, а успех
# определяем по коду возврата. Глобальный режим ошибок не меняется.
function Invoke-Psql {
    param([string[]]$Arguments)

    $previousPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $env:PGPASSWORD = $DB_PASSWORD
        $output = & psql @Arguments 2>&1
        $exitCode = $LASTEXITCODE
    } finally {
        $env:PGPASSWORD = $null
        $ErrorActionPreference = $previousPreference
    }

    return [pscustomobject]@{
        Output   = $output
        ExitCode = $exitCode
    }
}

# Пути к файлам SQL (учитывая структуру проекта)
$USERS_FILE = Join-Path $ProjectRoot "database\users.sql"
$INFRA_FILE = Join-Path $ProjectRoot "database\infrastructure.sql"
$EQUIPMENT_FILE = Join-Path $ProjectRoot "database\equipment.sql"
$GROUPS_FILE = Join-Path $ProjectRoot "database\groups.sql"
$LESSONS_FILE = Join-Path $ProjectRoot "database\lessons.sql"
$CHAT_FILE = Join-Path $ProjectRoot "database\chat.sql"
$BODY_FILE = Join-Path $ProjectRoot "database\body.sql"

Write-Host "Настройки подключения:" -ForegroundColor Yellow
Write-Host "Хост: $DB_HOST"
Write-Host "Порт: $DB_PORT"
Write-Host "База данных: $DB_NAME"
Write-Host "Пользователь: $DB_USER"
Write-Host ""

# Проверка наличия psql
function Test-Psql {
    try {
        $null = Get-Command psql -ErrorAction Stop
        return $true
    }
    catch {
        return $false
    }
}

if (-not (Test-Psql)) {
    Write-Host "Ошибка: psql не найден!" -ForegroundColor Red
    Write-Host "Установите PostgreSQL или добавьте в PATH" -ForegroundColor Yellow
    Write-Host "Скачать: https://www.postgresql.org/download/windows/" -ForegroundColor Blue
    Write-Host ""
    Write-Host "Путь к psql обычно: C:\Program Files\PostgreSQL\*\bin\psql.exe" -ForegroundColor Yellow
    exit 1
}

# Проверка наличия файлов
function Test-SqlFile($file) {
    if (-not (Test-Path $file)) {
        Write-Host "Ошибка: Файл $file не найден!" -ForegroundColor Red
        Write-Host "Текущая директория: $((Get-Location).Path)" -ForegroundColor Yellow
        Write-Host "Ожидаемый путь: $file" -ForegroundColor Yellow
        return $false
    }
    return $true
}

if (-not (Test-SqlFile $USERS_FILE)) { exit 1 }
if (-not (Test-SqlFile $INFRA_FILE)) { exit 1 }
if (-not (Test-SqlFile $EQUIPMENT_FILE)) { exit 1 }
if (-not (Test-SqlFile $GROUPS_FILE)) { exit 1 }
if (-not (Test-SqlFile $LESSONS_FILE)) { exit 1 }
if (-not (Test-SqlFile $CHAT_FILE)) { exit 1 }
if (-not (Test-SqlFile $BODY_FILE)) { exit 1 }


# Функция выполнения SQL-файла
function Execute-SqlFile {
    param(
        [string]$File,
        [string]$Description
    )
    
    Write-Host ""
    Write-Host "Выполнение: $Description..." -ForegroundColor Green
    Write-Host "Файл: $File" -ForegroundColor Gray

    $result = Invoke-Psql -Arguments @(
        '-v', 'ON_ERROR_STOP=1', '-h', $DB_HOST, '-p', $DB_PORT,
        '-U', $DB_USER, '-d', $DB_NAME, '-f', $File
    )

    if ($result.ExitCode -eq 0) {
        Write-Host "✓ $Description успешно выполнено" -ForegroundColor Green
        return $true
    }
    else {
        Write-Host "✗ Ошибка при выполнении $Description" -ForegroundColor Red
        Write-Host "Код ошибки: $($result.ExitCode)" -ForegroundColor Red
        Write-Host "Детали:" -ForegroundColor Yellow
        Write-Host $result.Output -ForegroundColor Red
        return $false
    }
}

# Проверка подключения к PostgreSQL
Write-Host "Проверка подключения к PostgreSQL..." -ForegroundColor Yellow
$test = Invoke-Psql -Arguments @(
    '-h', $DB_HOST, '-p', $DB_PORT, '-U', $DB_USER,
    '-c', 'SELECT version();'
)

if ($test.ExitCode -eq 0) {
    Write-Host "✓ Подключение к PostgreSQL успешно" -ForegroundColor Green
    $postgresVersion = ($test.Output | Select-String "PostgreSQL").ToString()
    Write-Host "Версия: $postgresVersion" -ForegroundColor Gray
}
else {
    Write-Host "✗ Не удалось подключиться к PostgreSQL" -ForegroundColor Red
    Write-Host "Убедитесь что:" -ForegroundColor Yellow
    Write-Host "1. Служба PostgreSQL запущена (Win+R -> services.msc)" -ForegroundColor Yellow
    Write-Host "2. Порт $DB_PORT открыт" -ForegroundColor Yellow
    Write-Host "3. Пользователь '$DB_USER' существует" -ForegroundColor Yellow
    Write-Host "4. Пароль правильный (по умолчанию: postgres)" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Проверьте службы командой: Get-Service postgresql*" -ForegroundColor Cyan
    exit 1
}

# 1. Проверка/создание базы данных
Write-Host ""
Write-Host "Проверка базы данных '$DB_NAME'..." -ForegroundColor Yellow
$list = Invoke-Psql -Arguments @('-h', $DB_HOST, '-p', $DB_PORT, '-U', $DB_USER, '-lqt')
if ($list.ExitCode -ne 0) {
    Write-Host "✗ Не удалось получить список баз данных" -ForegroundColor Red
    Write-Host $list.Output -ForegroundColor Red
    exit 1
}
$dbExists = $false
foreach ($line in $list.Output) {
    if ($line -match "\s+$DB_NAME\s+\|") {
        $dbExists = $true
        break
    }
}

if ($dbExists) {
    # Базовые скрипты делают DROP TABLE ... CASCADE и теряют внешние ключи
    # таблиц, созданных миграциями (appointments, audit_log, service_purchases).
    # Поэтому demo-база пересоздаётся целиком.
    Write-Host "Пересоздание базы данных '$DB_NAME'..." -ForegroundColor Yellow
    $drop = Invoke-Psql -Arguments @(
        '-h', $DB_HOST, '-p', $DB_PORT, '-U', $DB_USER, '-d', 'postgres',
        '-q', '-c', "DROP DATABASE `"$DB_NAME`" WITH (FORCE)"
    )
    if ($drop.ExitCode -ne 0) {
        Write-Host "✗ Не удалось удалить базу данных '$DB_NAME'" -ForegroundColor Red
        Write-Host $drop.Output -ForegroundColor Red
        exit 1
    }
    $dbExists = $false
}

if (-not $dbExists) {
    Write-Host "Создание базы данных '$DB_NAME'..." -ForegroundColor Yellow
    $create = Invoke-Psql -Arguments @(
        '-h', $DB_HOST, '-p', $DB_PORT, '-U', $DB_USER, '-d', 'postgres',
        '-q', '-c', "CREATE DATABASE `"$DB_NAME`""
    )

    if ($create.ExitCode -eq 0) {
        Write-Host "✓ База данных '$DB_NAME' создана" -ForegroundColor Green
    }
    else {
        Write-Host "✗ Ошибка при создании базы данных" -ForegroundColor Red
        Write-Host $create.Output -ForegroundColor Red
        exit 1
    }
}

# 2. Выполнение основных файлов схемы
if (-not (Execute-SqlFile -File $USERS_FILE -Description "Базовая структура (Пользователи, Роли)")) { exit 1 }
if (-not (Execute-SqlFile -File $INFRA_FILE -Description "Структура инфраструктуры (Здания, Помещения)")) { exit 1 }
if (-not (Execute-SqlFile -File $EQUIPMENT_FILE -Description "Структура оборудования")) { exit 1 }
if (-not (Execute-SqlFile -File $GROUPS_FILE -Description "Структура таблиц для Групп")) { exit 1 }
if (-not (Execute-SqlFile -File $LESSONS_FILE -Description "Структура таблиц для Занятий и Планов")) { exit 1 }
if (-not (Execute-SqlFile -File $CHAT_FILE -Description "Структура таблиц для Чата")) { exit 1 }
if (-not (Execute-SqlFile -File $BODY_FILE -Description "Структура и данные для Рекомендаций")) { exit 1 }

# 3. Версионированные миграции: audit_log, настройки, домен услуг.
#    Новые таблицы и справочники создаются здесь, а не отдельным скриптом:
#    один источник истины — database/migrations.
#    Все миграции идемпотентны, применённые фиксируются в schema_migrations.
Write-Host ""
Write-Host "Применение миграций из database/migrations..." -ForegroundColor Green
Push-Location (Join-Path $ProjectRoot "backend")
& dart run bin/migrate.dart 2>&1 | ForEach-Object { Write-Host "  $_" }
$migrationsExitCode = $LASTEXITCODE
Pop-Location

if ($migrationsExitCode -ne 0) {
    Write-Host "✗ Ошибка при применении миграций" -ForegroundColor Red
    exit 1
}
Write-Host "✓ Миграции применены" -ForegroundColor Green

# 5. Выполнение Dart-сидера для наполнения данными
if ($SkipSeed) {
    Write-Host ""
    Write-Host "Сидирование пропущено (-SkipSeed): база остаётся пустой." -ForegroundColor Yellow
} else {
    Write-Host ""
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host "Наполнение базы данными в режиме '$Mode'..." -ForegroundColor Green
    Push-Location (Join-Path $ProjectRoot "backend")
    & dart run bin/seed.dart --$Mode 2>&1 | ForEach-Object { Write-Host "  " $_ }
    if ($LASTEXITCODE -ne 0) {
        Write-Host "✗ Ошибка при выполнении seed.dart" -ForegroundColor Red
        Pop-Location
        exit 1
    }
    Pop-Location

    # Дополнение: расписание и занятия центра для проверки восстановления
    # после снятия закрытий. Только поверх сида, иначе нечего дополнять.
    if ($WithScheduleDemo) {
        if ($Mode -ne 'medium') {
            Write-Host "✗ -WithScheduleDemo доступен только с -Mode medium" -ForegroundColor Red
            exit 1
        }
        Write-Host ""
        Write-Host "Дополнение: расписание и занятия для проверки восстановления..." -ForegroundColor Green
        Push-Location (Join-Path $ProjectRoot "backend")
        try {
            & dart run bin/seed_schedule_demo.dart 2>&1 | ForEach-Object { Write-Host "  $_" }
            $scheduleExitCode = $LASTEXITCODE
        } finally {
            Pop-Location
        }
        if ($scheduleExitCode -ne 0) {
            Write-Host "✗ Ошибка при создании демо-расписания" -ForegroundColor Red
            exit 1
        }
    }
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Инициализация завершена успешно!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Проверка итоговых данных
Write-Host "Проверка итоговых данных..." -ForegroundColor Yellow
$summary = @"
SELECT 'buildings' as table_name, COUNT(*) as records FROM buildings
UNION ALL
SELECT 'roles', COUNT(*) FROM roles
UNION ALL
SELECT 'users', COUNT(*) FROM users
UNION ALL
SELECT 'services', COUNT(*) FROM services
UNION ALL
SELECT 'service_types', COUNT(*) FROM service_types
UNION ALL
SELECT 'specializations', COUNT(*) FROM specializations
ORDER BY table_name;
"@

$summaryResult = Invoke-Psql -Arguments @(
    '-h', $DB_HOST, '-p', $DB_PORT, '-U', $DB_USER, '-d', $DB_NAME,
    '-c', $summary
)
if ($summaryResult.ExitCode -eq 0) {
    $summaryResult.Output | ForEach-Object { Write-Host $_ -ForegroundColor Gray }
}
else {
    Write-Host "✗ Не удалось получить сводку" -ForegroundColor Red
    Write-Host $summaryResult.Output -ForegroundColor Red
}
