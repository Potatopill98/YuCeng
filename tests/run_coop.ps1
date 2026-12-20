param(
    [ValidateSet(2,4)] [int] $Players = 4,
    [string] $Godot = (Join-Path $PSScriptRoot '..\..\godot_engine\Godot_v4.7.2-stable_win64_console.exe')
)
$ErrorActionPreference = 'Stop'
$game = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$engine = (Resolve-Path -LiteralPath $Godot).Path
$logs = (New-Item -ItemType Directory -Path (Join-Path ([IO.Path]::GetTempPath()) ("ExtraFloor-QA-"+[guid]::NewGuid().ToString('N')))).FullName
Write-Output "Logs in $logs"
$jobs = @()
foreach ($slot in 1..$Players) {
    $opts = @('--headless','--path','.','--log-file',('"' + $logs + '\engine-' + $slot + '.log"'),'--max-fps','90','--','--net-test')
    if ($Players -eq 4) { $opts += '--four' }
    if ($slot -eq 1) { $opts += '--host' }
    $jobs += Start-Process -FilePath $engine -WorkingDirectory $game -ArgumentList $opts -WindowStyle Hidden -RedirectStandardOutput "$logs\$slot.log" -RedirectStandardError "$logs\$slot.err" -PassThru
    if ($slot -eq 1) { Start-Sleep -Milliseconds 1700 }
}
$ok = $true
foreach ($slot in 1..$Players) {
    $job = $jobs[$slot-1]
    if (-not $job.WaitForExit(90000)) { throw "Timed out on player $slot" }
    $out = Get-Content -LiteralPath "$logs\$slot.log" -Raw
    $err = Get-Content -LiteralPath "$logs\$slot.err" -Raw
    if ($job.ExitCode -ne 0 -or $out -notmatch 'OFFICE TESTS FAILED 0' -or $err -or $out -match '(?m)^FAIL ') {
        $ok = $false
        Write-Output $out
        Write-Output $err
    } else {
        Write-Output "P$slot passed"
    }
}
if (-not $ok) { throw 'Network test failed' }
Write-Output "COOP_OK $Players"
