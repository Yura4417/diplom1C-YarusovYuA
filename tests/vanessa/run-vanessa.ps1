# Запуск Vanessa Automation (single) для конфигурации fonecmid-diplom.
# Файл сохранён в UTF-8 с BOM: корректно читается и PowerShell 5.1, и PowerShell 7.
$ErrorActionPreference = "Stop"

$v8     = "C:\Program Files (x86)\1cv8\8.3.27.2342\bin\1cv8.exe"
$epf    = "C:\1C_Инструменты\vanessa-automation-single.epf"
$base   = "C:\Users\Yura\Documents\fonemcid-db"
$user   = "Администратор"
$outDir = "C:\va"

Write-Host "Проверка путей..."
Write-Host "  PSVersion: $($PSVersionTable.PSVersion)"

if (-not (Test-Path $v8))  { Write-Host "НЕ НАЙДЕНА платформа: $v8";  Read-Host "Enter"; exit 1 }
if (-not (Test-Path $epf)) { Write-Host "НЕ НАЙДЕНА обработка: $epf"; Read-Host "Enter"; exit 1 }
if (-not (Test-Path $base)){ Write-Host "НЕ НАЙДЕНА база: $base";     Read-Host "Enter"; exit 1 }

if (-not (Test-Path $outDir)) { New-Item -ItemType Directory -Path $outDir | Out-Null }
$outFile = Join-Path $outDir "1c-out.txt"
foreach ($f in @($outFile, (Join-Path $outDir "status.log"), (Join-Path $outDir "vanessa.log"))) {
    if (Test-Path $f) { Remove-Item $f -Force }
}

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
    "/CStartFeaturePlayer;VAParams=$outDir\VAParams.json"
)

$p = Start-Process -FilePath $v8 -ArgumentList $argumentList -PassThru

# Предупреждение лицензии «для разработки» выводится при каждом старте клиента
# и не отключается ключами /DisableStartupMessages — подтверждаем его автоматически.
$wshell  = New-Object -ComObject WScript.Shell
$deadline = (Get-Date).AddMinutes(15)
while (-not $p.HasExited -and (Get-Date) -lt $deadline) {
    Start-Sleep -Seconds 2
    if ($wshell.AppActivate('1С:Предприятие')) {
        Start-Sleep -Milliseconds 700
        $wshell.SendKeys('{ENTER}')
    }
}
$p.WaitForExit()

Write-Host ""
Write-Host "Код возврата 1С: $($p.ExitCode)"

if (Test-Path $outFile) {
    Write-Host "Сообщение платформы ($outFile):"
    Get-Content $outFile | ForEach-Object { Write-Host $_ }
}

Write-Host ""
Write-Host "=== Итог прогона ==="

$logFile    = Join-Path $outDir "vanessa.log"
$statusFile = Join-Path $outDir "status.log"

if (Test-Path $logFile) {
    $log = Get-Content $logFile -Encoding UTF8
    $scenarioNames = $log | Select-String -Pattern 'Сценарий:\s*(.+)$' | ForEach-Object { $_.Matches[0].Groups[1].Value.Trim() }
    $failedSteps   = $log | Select-String -Pattern '\) не выполнен'
    Write-Host ("Сценариев в наборе: {0}" -f $scenarioNames.Count)
    $i = 0
    foreach ($name in $scenarioNames) { $i++; Write-Host ("  {0}. {1}" -f $i, $name) }
    Write-Host ("Неуспешных шагов: {0}" -f $failedSteps.Count)
} else {
    Write-Host "Лог $logFile не создан."
}

if (Test-Path $statusFile) {
    $status = (Get-Content $statusFile -Encoding UTF8 | Select-Object -First 1).Trim()
    Write-Host "Статус (status.log): $status"
}

Write-Host ""
Read-Host "Нажмите Enter для закрытия"
