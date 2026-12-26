# init_seed_schedule.ps1 - Демо-расписание и занятия для проверки восстановления
# после снятия закрытий центра/помещения.
#
# Запускать поверх базы, наполненной через seed --medium:
#   .\utils\init_seed_schedule.ps1
#   .\utils\init_seed_schedule.ps1 -NoReset
#
# Первые занятия демо-слотов создаются в ближайший доступный полный час
# в рабочие часы центра (с учётом часов залов); далее — ежедневно.
# Первые занятия групп ставятся в ближайшие свободные часы (K-pop — в приоритете).
#
# Скрипт использует backend\.env.dev (как init_db_dev.ps1), базу не пересоздаёт.
# Повторный запуск по умолчанию удаляет прошлый демо-набор и создаёт новый.

param(
    # Не удалять прошлый демо-набор (по умолчанию удаляется).
    [switch]$NoReset
)

$ErrorActionPreference = 'Stop'
$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$envFile = Join-Path $ProjectRoot 'backend\.env.dev'

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Демо-расписание для проверки восстановления занятий" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

if (-not (Test-Path $envFile)) {
    Write-Host "✗ Не найден env-файл: $envFile" -ForegroundColor Red
    exit 1
}

if (-not (Get-Command dart -ErrorAction SilentlyContinue)) {
    Write-Host "✗ dart не найден в PATH" -ForegroundColor Red
    exit 1
}

$dartArgs = @('run', 'bin/seed_schedule_demo.dart')
if (-not $NoReset) {
    $dartArgs += '--reset'
}

# Native-команды пишут прогресс/ошибки в stderr; при ErrorActionPreference=Stop
# PowerShell превращает это в NativeCommandError и обрывает вывод. На время
# вызова dart переключаемся на Continue, код возврата проверяем сами.
$previousPreference = $ErrorActionPreference
$ErrorActionPreference = 'Continue'
Push-Location (Join-Path $ProjectRoot 'backend')
try {
    # Дополнение требует миграцию восстановления занятий; накатываем
    # неприменённые миграции, чтобы не падать на старой dev-базе.
    Write-Host "Применение миграций..." -ForegroundColor Yellow
    & dart run bin/migrate.dart 2>&1 | ForEach-Object { Write-Host "  $_" }
    $migrationsExitCode = $LASTEXITCODE
    if ($migrationsExitCode -eq 0) {
        & dart @dartArgs 2>&1 | ForEach-Object { Write-Host $_ }
        $exitCode = $LASTEXITCODE
    } else {
        $exitCode = $migrationsExitCode
    }
} finally {
    Pop-Location
    $ErrorActionPreference = $previousPreference
}

if ($exitCode -ne 0) {
    Write-Host "✗ Ошибка при создании демо-расписания" -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "✓ Демо-расписание создано" -ForegroundColor Green
Write-Host "  Первые занятия демо-слотов — в ближайший доступный час работы центра." -ForegroundColor Green
Write-Host "  Первые занятия групп — в ближайшие свободные часы." -ForegroundColor Green
Write-Host ""
Write-Host "Что проверить в приложении:" -ForegroundColor Yellow
Write-Host "  0. «Тренировочные группы» → «K-pop фитнес» и «Группа Тренерова»:"
Write-Host "     расписание, ближайшие занятия и объявления."
Write-Host "  1. «Закрытия центра» → «Праздник: закрытие уже снято» →"
Write-Host "     «Восстановить занятия» — занятия вернутся в расписание."
Write-Host "  2. «Закрытия центра» → «Техзакрытие: проверка восстановления» →"
Write-Host "     «Отменить закрытие» → в SnackBar «Восстановить занятия»."
Write-Host "  3. «Закрытия помещений» → «Ремонт кардио-зала» →"
Write-Host "     «Отменить закрытие» → «Восстановить занятия»."
Write-Host "  4. «Закрытия центра» → «Праздник: конфликт восстановления» →"
Write-Host "     «Восстановить занятия»: занятие первого слота пропущено (тренер/зал"
Write-Host "     занят), остальные вернутся в расписание."
Write-Host ""
