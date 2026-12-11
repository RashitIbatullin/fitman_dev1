# seed_schedule_demo.ps1 - Демо-расписание и занятия для проверки восстановления
# после снятия закрытий центра/помещения.
#
# Запускать поверх базы, наполненной через seed --medium:
#   .\utils\seed_schedule_demo.ps1
#   .\utils\seed_schedule_demo.ps1 -NoReset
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

Push-Location (Join-Path $ProjectRoot 'backend')
try {
    & dart @dartArgs
    $exitCode = $LASTEXITCODE
} finally {
    Pop-Location
}

if ($exitCode -ne 0) {
    Write-Host "✗ Ошибка при создании демо-расписания" -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "✓ Демо-расписание создано" -ForegroundColor Green
Write-Host ""
Write-Host "Что проверить в приложении:" -ForegroundColor Yellow
Write-Host "  1. «Закрытия центра» → «Праздник: закрытие уже снято» →"
Write-Host "     «Восстановить занятия» — три занятия вернутся в расписание."
Write-Host "  2. «Закрытия центра» → «Техзакрытие: проверка восстановления» →"
Write-Host "     «Отменить закрытие» → в SnackBar «Восстановить занятия»."
Write-Host "  3. «Закрытия помещений» → «Ремонт кардио-зала» →"
Write-Host "     «Отменить закрытие» → «Восстановить занятия»."
Write-Host "  4. «Закрытия центра» → «Праздник: конфликт восстановления» →"
Write-Host "     «Восстановить занятия»: 10:00 пропущено (тренер/зал занят),"
Write-Host "     два других занятия восстановятся."
Write-Host ""
