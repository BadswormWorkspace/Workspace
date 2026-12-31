#Requires -Version 7
<#
Writes summary.md for a folder baseline.ps1 filled: the probe's frames by run
and phase, the GPU's peaks, and the lines of the benches' own reports.

  -Folder       the series' folder
  -FightFrames  the frames a fight bench measures, its --bench-frames

A probe's file holds every frame of the run; the measured ones are its last:
the scale bench quits after its last phase, the fight bench after its last
measured frame. A phase's first frame is left out: in the probe it holds the
jump of the camera, which the bench's own times do not.
#>
param(
  [Parameter(Mandatory)] [string]$Folder,
  [int]$FightFrames = 12000
)
$ErrorActionPreference = 'Stop'
[Threading.Thread]::CurrentThread.CurrentCulture = [Globalization.CultureInfo]::InvariantCulture

$PhaseFrames = 1200
$Phases = 'drive', 'collapse', 'dig', 'burst'

function Get-Percentile($Rows, [string]$Column, [double]$Share) {
  $sorted = @($Rows | ForEach-Object { [double]$_.$Column } | Sort-Object)
  $sorted[[math]::Min([int][math]::Floor($sorted.Count * $Share), $sorted.Count - 1)]
}

function Get-Highest($Rows, [string]$Column) { ($Rows | ForEach-Object { [double]$_.$Column } | Measure-Object -Maximum).Maximum }

function Format-Block([string]$Run, [string]$Phase, $Rows) {
  '| {0} | {1} | {2:n2} | {3:n2} | {4:n2} | {5:n2} | {6:n2} | {7:n0} | {8:n0} | {9:n0} | {10:n0} |' -f $Run, $Phase,
    (Get-Percentile $Rows 'delta_ms' 0.5), (Get-Percentile $Rows 'delta_ms' 0.95), (Get-Highest $Rows 'delta_ms'),
    (Get-Percentile $Rows 'render_cpu_ms' 0.95), (Get-Percentile $Rows 'render_gpu_ms' 0.95),
    (Get-Percentile $Rows 'draw_calls' 0.95), (Get-Percentile $Rows 'primitives' 0.95),
    (Get-Highest $Rows 'video_mb'), (Get-Highest $Rows 'static_mb')
}

$Folder = (Resolve-Path -LiteralPath $Folder).Path
$text = @('# Graphics baseline', '')
$machine = Join-Path $Folder 'machine.txt'
if (Test-Path -LiteralPath $machine) { $text += @(Get-Content -LiteralPath $machine | ForEach-Object { "- $_" }) + '' }

$text += @(
  '## Probe runs', ''
  '| run | phase | frame p50 ms | frame p95 ms | frame max ms | render CPU p95 ms | render GPU p95 ms | draw calls p95 | primitives p95 | video MB, peak | static MB, peak |'
  '|---|---|---|---|---|---|---|---|---|---|---|'
)
foreach ($file in Get-ChildItem -LiteralPath $Folder -Filter '*-frames.csv' | Sort-Object Name) {
  $run = $file.Name -replace '-frames\.csv$', ''
  if ($run -eq 'check') { continue }
  $rows = @(Import-Csv -LiteralPath $file.FullName)
  if ($run -like 'scale*') {
    $measured = $PhaseFrames * $Phases.Count
    if ($rows.Count -lt $measured) { $text += "| $run | incomplete: $($rows.Count) frames | | | | | | | | | |"; continue }
    $first = $rows.Count - $measured
    foreach ($at in 0..($Phases.Count - 1)) {
      $from = $first + $at * $PhaseFrames
      $text += Format-Block $run $Phases[$at] $rows[($from + 1)..($from + $PhaseFrames - 1)]
    }
  } else {
    if ($rows.Count -lt $FightFrames) { $text += "| $run | incomplete: $($rows.Count) frames | | | | | | | | | |"; continue }
    $text += Format-Block $run 'fight' $rows[($rows.Count - $FightFrames)..($rows.Count - 1)]
  }
}

$text += @('', '## GPU', '', 'The GPU''s memory is the whole machine''s; the first sample is before the game starts.', '',
  '| run | memory first MB | memory peak MB | temperature peak C |', '|---|---|---|---|')
foreach ($file in Get-ChildItem -LiteralPath $Folder -Filter '*-gpu.csv' | Sort-Object Name) {
  # A line the sampler was stopped in the middle of has fewer fields.
  $samples = @(Get-Content -LiteralPath $file.FullName | Where-Object { @($_ -split ',').Count -eq 6 })
  if (-not $samples.Count) { continue }
  $memory = @($samples | ForEach-Object { [double]($_ -split ',')[2] })
  $heat = @($samples | ForEach-Object { [double]($_ -split ',')[4] })
  $text += '| {0} | {1:n0} | {2:n0} | {3:n0} |' -f ($file.Name -replace '-gpu\.csv$', ''), $memory[0],
    ($memory | Measure-Object -Maximum).Maximum, ($heat | Measure-Object -Maximum).Maximum
}

$text += @('', '## The benches'' own lines', '')
foreach ($file in Get-ChildItem -LiteralPath $Folder -Filter '*.log' | Sort-Object Name) {
  $lines = @(Get-Content -LiteralPath $file.FullName -Encoding utf8 |
      Where-Object { $_ -match '^(renderer|window|load|drive|collapse|dig|burst|memory after|frame time ms|projectile update|driven|enemies):|ERROR|WARNING' })
  $text += @("### $($file.BaseName)", '', '```') + $lines + @('```', '')
}

Set-Content -LiteralPath (Join-Path $Folder 'summary.md') -Value $text -Encoding utf8
"written: $(Join-Path $Folder 'summary.md')"
