# Запуск Vanessa Automation (single) для конфигурации fonecmid-diplom.
# Перед запуском поправьте пути в блоке "Настройки" под свой компьютер.
$ErrorActionPreference = "Stop"

# --- Настройки ---
$v8      = "C:\Program Files (x86)\1cv8\8.3.27.2342\bin\1cv8.exe"
$epf     = "C:\1C_Инструменты\vanessa-automation-single.epf"
$base    = "C:\Users\Yura\Documents\fonemcid-db"
$user    = "ПетровИФ"
$outDir  = "C:\va"
$params  = "StartFeaturePlayer;VAParams=$outDir\VAParams.json"
# ------------------

$outFile = Join-Path $outDir "1c-out.txt"

if (-not (Test-Path $outDir)) { New-Item -ItemType Directory -Path $outDir | Out-Null }
if (Test-Path $outFile) { Remove-Item $outFile -Force }

Write-Host "Запуск Vanessa Automation..."
Write-Host "  платформа: $v8"
Write-Host "  обработка: $epf"
Write-Host "  база:      $base"

$argumentList = @(
    "ENTERPRISE",
    "/F", $base,
    "/N$user",
    "/Execute", $epf,
    "/TESTMANAGER",
    "/DisableStartupDialogs",
    "/DisableStartupMessages",
    "/Out", $outFile,
    "/C$params"
)

$p = Start-Process -FilePath $v8 -ArgumentList $argumentList -PassThru -Wait

Write-Host ""
Write-Host "Код возврата 1С: $($p.ExitCode)"
Write-Host ""

if (Test-Path $outFile) {
    Write-Host "Сообщение платформы ($outFile):"
    Write-Host "----------------------------------------"
    Get-Content $outFile | ForEach-Object { Write-Host $_ }
    Write-Host "----------------------------------------"
} else {
    Write-Host "Файл $outFile не создан."
}

Write-Host ""
Write-Host "=== Итог прогона ==="

$logFile    = Join-Path $outDir "vanessa.log"
$statusFile = Join-Path $outDir "status.log"

if (Test-Path $logFile) {
    $scenarioNames = Select-String -Path $logFile -Pattern 'Сценарий:\s*(.+)$' -Encoding UTF8 |
        ForEach-Object { $_.Matches[0].Groups[1].Value.Trim() }

    $failedSteps = Select-String -Path $logFile -Pattern '\) не выполнен' -Encoding UTF8
    $failedList  = Select-String -Path $logFile -Pattern '^Failed scenarios:\s*(.+)$' -Encoding UTF8

    Write-Host ("Сценариев в наборе: {0}" -f $scenarioNames.Count)
    $i = 0
    foreach ($name in $scenarioNames) {
        $i++
        Write-Host ("  {0}. {1}" -f $i, $name)
    }
    Write-Host ("Неуспешных шагов: {0}" -f $failedSteps.Count)
    if ($failedList.Count -gt 0) {
        Write-Host "Проваленные сценарии:"
        foreach ($line in $failedList) { Write-Host ("  " + $line.Matches[0].Groups[1].Value.Trim()) }
    } else {
        Write-Host "Проваленных сценариев нет"
    }
} else {
    Write-Host "Лог $logFile не найден — состав выполненных сценариев неизвестен."
}

if (Test-Path $statusFile) {
    $status = (Get-Content $statusFile -Encoding UTF8 | Select-Object -First 1).Trim()
    if ($status -eq "0") {
        Write-Host "Статус (status.log): 0 — все сценарии прошли"
    } else {
        Write-Host "Статус (status.log): $status — есть ошибки, подробности в логе"
    }
}

Write-Host ""
Write-Host "Лог шагов:  $logFile"
Write-Host "Статус:     $statusFile"
Read-Host "Нажмите Enter для закрытия"
