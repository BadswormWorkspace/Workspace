#Requires -Version 7
<#
Writes what the machine is doing, one line of JSON about every two seconds, until the
file -Stop appears or the process -Root ends. check-load.mjs reads it. It changes
nothing and starts only nvidia-smi.

"Ours" is -Root and all it started, this recorder included. Everything else is
"others", by name, with the processor in percent of one core. The names stay in the
results on this computer and go into no page and no pull request.
#>
param(
  [Parameter(Mandatory)] [string]$Out,
  [Parameter(Mandatory)] [string]$Stop,
  [Parameter(Mandatory)] [int]$Root,
  [double]$Every = 2
)
$ErrorActionPreference = 'Stop'
[Threading.Thread]::CurrentThread.CurrentCulture = [Globalization.CultureInfo]::InvariantCulture
$session = New-CimSession
$counters = 'SELECT Name,IDProcess,CreatingProcessID,PercentProcessorTime,IOReadBytesPersec,IOWriteBytesPersec FROM Win32_PerfFormattedData_PerfProc_Process'
# Windows needs one look to compare the next with, and the first can take ten seconds.
$null = Get-CimInstance -CimSession $session -Query $counters
$ours = [Collections.Generic.HashSet[int]]::new()
$null = $ours.Add($Root)
$watch = [Diagnostics.Stopwatch]::StartNew()
$due = 0.0
try {
  while (-not (Test-Path -LiteralPath $Stop) -and (Get-Process -Id $Root -ErrorAction Ignore)) {
    $at = $watch.Elapsed.TotalSeconds
    $all = @(Get-CimInstance -CimSession $session -Query $counters |
      Where-Object { $_.IDProcess -ne 0 })  # the idle time, and the total
    # A program stays ours when the one that started it has ended.
    do { $before = $ours.Count; foreach ($one in $all) { if ($ours.Contains([int]$one.CreatingProcessID)) { $null = $ours.Add([int]$one.IDProcess) } } } while ($ours.Count -gt $before)
    $mine = @{ cpu = 0.0; io = 0.0 }
    $others = @{}
    foreach ($one in $all) {
      $cpu = [double]$one.PercentProcessorTime
      $io = [double]$one.IOReadBytesPersec + [double]$one.IOWriteBytesPersec
      if ($ours.Contains([int]$one.IDProcess)) { $mine.cpu += $cpu; $mine.io += $io; continue }
      if ($cpu -eq 0 -and $io -eq 0) { continue }
      $name = $one.Name -replace '#\d+$'
      if (-not $others.ContainsKey($name)) { $others[$name] = @{ name = $name; cpu = 0.0; io = 0.0 } }
      $others[$name].cpu += $cpu
      $others[$name].io += $io
    }
    $disks = @(Get-CimInstance -CimSession $session -Query "SELECT PercentIdleTime FROM Win32_PerfFormattedData_PerfDisk_PhysicalDisk WHERE Name<>'_Total'")
    $card = try { @((& nvidia-smi --query-gpu=utilization.gpu,memory.used,clocks.sm,temperature.gpu --format=csv,noheader,nounits) -split ',' | ForEach-Object { [double]$_.Trim() }) } catch { @() }
    $line = [ordered]@{
      t = [Math]::Round($at, 2)
      at = Get-Date -Format 'HH:mm:ss'
      threads = [Environment]::ProcessorCount
      ours = $mine
      others_cpu = ($others.Values | ForEach-Object { $_.cpu } | Measure-Object -Sum).Sum ?? 0
      others_io = ($others.Values | ForEach-Object { $_.io } | Measure-Object -Sum).Sum ?? 0
      others = @($others.Values | Sort-Object { $_.cpu }, { $_.io } -Descending)
      disk_busy = 100 - ($disks | Measure-Object PercentIdleTime -Minimum).Minimum
      gpu = $card.Count -eq 4 ? $card[0] : $null
      gpu_mb = $card.Count -eq 4 ? $card[1] : $null
      gpu_mhz = $card.Count -eq 4 ? $card[2] : $null
      gpu_c = $card.Count -eq 4 ? $card[3] : $null
    }
    [IO.File]::AppendAllText($Out, (ConvertTo-Json $line -Compress -Depth 4) + "`n")
    $due = [Math]::Max($due + $Every, $watch.Elapsed.TotalSeconds)
    Start-Sleep -Milliseconds ([int](1000 * [Math]::Max(0, $due - $watch.Elapsed.TotalSeconds)))
  }
} finally { Remove-CimSession $session }
