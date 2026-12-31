#Requires -Version 7
<#
The rendered runs of Scrap Arena's scale bench for cube structures plan 1c's
gate, each on a quiet machine, with the other processes' CPU share recorded
(D9a).

  -Out        the output folder; made if missing
  -Runs       how many runs, one after the other
  -Name       what the runs' files are called: <Name>-1.log, .csv, ...
  -ExtraArgs  the arguments after "--", one string for each
  -Game       the game folder; without it, the one of this checkout
  -Godot      Godot 4.8's console program; without it, the GODOT variable's
  -Scene      the scene
  -ShowOnly   prints the command of each run and starts nothing

Before a run: no Godot or Blender process may run, and the mean of 15 samples
of the others' share must be under 30 %. Nothing is ever stopped, and no run is
ever made again. A run whose files are already there is refused.

Each run leaves, beside <Name>-summary.txt, which has all that is printed:
  <Name>-<i>.log            the run's whole output
  <Name>-<i>.csv            the others' share, a sample a second
  <Name>-<i>-processes.txt  every process seen in the 15 samples before the run,
                            with its mean and highest share
  <Name>-<i>-busy.csv       the five that used the most in each sample of the run
The last two have only names and ids.

Call it from PowerShell 7 with &, not pwsh -File, which takes a value that begins
with a dash for a parameter.

Exit codes: 0 all runs made; 1 not quiet within the limit, or the runs could
not start; 2 all runs made, one or more with an exit code other than 0.

-TestCommand, with -TestArguments, runs another command in Godot's place, to try
this script; only with it do -TestShare and -TestMinutes change the limits.
#>
param(
  [Parameter(Mandatory)] [string]$Out,
  [ValidateRange(1, 20)] [int]$Runs = 1,
  [string]$Name = 'run',
  [string[]]$ExtraArgs = @(),
  [string]$Game = "$PSScriptRoot/../../game",
  [string]$Godot = $env:GODOT,
  [string]$Scene = 'res://scenes/scale_bench.tscn',
  [switch]$ShowOnly,
  [string]$TestCommand = '',
  [string]$TestArguments = '',
  [double]$TestShare = -1,
  [double]$TestMinutes = -1
)
$ErrorActionPreference = 'Stop'
# Points, not Italian commas, in every number written.
[Threading.Thread]::CurrentThread.CurrentCulture = [Globalization.CultureInfo]::InvariantCulture

$QuietShare = 30.0
$QuietSamples = 15
$WaitMinutes = 30.0
if ($TestCommand) {
  if ($TestShare -ge 0) { $QuietShare = $TestShare }
  if ($TestMinutes -ge 0) { $WaitMinutes = $TestMinutes }
} elseif ($TestShare -ge 0 -or $TestMinutes -ge 0) {
  throw 'The limits are the plan''s (D9a): -TestShare and -TestMinutes are only for -TestCommand.'
}

function Write-Note([string]$Text) {
  Write-Host $Text
  # A summary that another program holds must not end a set of runs.
  try { Add-Content -LiteralPath $summary -Value $Text -Encoding utf8 } catch { Write-Host "not in the summary: $_" }
}

# One look at every process's CPU counter: D9a's command, with the processes
# kept beside their sum. $Root is the process the run was started as, 0 before
# the run: it and all it started are left out.
function Read-Share([int]$Root) {
  $all = @(Get-CimInstance Win32_PerfFormattedData_PerfProc_Process)
  $run = @()
  if ($Root) {
    $run = @($Root)
    # Not one older than the run, whose parent's id was only used before.
    $age = ($all | Where-Object IDProcess -eq $Root | Select-Object -First 1).ElapsedTime
    do {
      $more = @($all | Where-Object { $_.CreatingProcessID -in $run -and $_.IDProcess -notin $run -and $_.IDProcess -ne 0 -and $_.ElapsedTime -le $age } | ForEach-Object { [int]$_.IDProcess })
      $run += $more
    } while ($more.Count)
  }
  $busy = @($all | Where-Object { $_.IDProcess -notin (@(0) + $run) })
  [pscustomobject]@{
    At    = Get-Date
    Share = ($busy | Measure-Object PercentProcessorTime -Sum).Sum / [Environment]::ProcessorCount
    Run   = $run
    Busy  = $busy
  }
}

function Wait-Second([datetime]$From) {
  $left = 1000 - ((Get-Date) - $From).TotalMilliseconds
  if ($left -gt 0) { Start-Sleep -Milliseconds $left }
}

function Get-Median([double[]]$Values) {
  $sorted = @($Values | Sort-Object)
  $half = [math]::Floor($sorted.Count / 2)
  if ($sorted.Count % 2) { $sorted[$half] } else { ($sorted[$half - 1] + $sorted[$half]) / 2 }
}

function Format-Shares([double[]]$Values) {
  if (-not $Values.Count) { return 'no sample' }
  $measured = $Values | Measure-Object -Average -Maximum
  'mean {0:n1} %, median {1:n1} %, highest {2:n1} % ({3} samples, {4} over 100 %: counter errors)' -f `
    $measured.Average, (Get-Median $Values), $measured.Maximum, $Values.Count, @($Values | Where-Object { $_ -gt 100 }).Count
}

function Get-ShareOf($Process) { $Process.PercentProcessorTime / [Environment]::ProcessorCount }

# Windows numbers the processes of one name: "bash#3".
function Get-PlainName($Process) { $Process.Name -replace '#\d+$', '' }

# What else runs on the machine: every process of some samples, with its mean
# and highest share, 0 in the samples it was not in; the busiest first.
function Measure-Processes($Samples) {
  $seen = @{}
  foreach ($sample in $Samples) {
    foreach ($process in $sample.Busy) {
      $key = "$($process.IDProcess) $(Get-PlainName $process)"
      if (-not $seen.ContainsKey($key)) {
        $seen[$key] = [pscustomobject]@{ Name = Get-PlainName $process; Id = $process.IDProcess; Mean = 0.0; Highest = 0.0 }
      }
      $share = Get-ShareOf $process
      $seen[$key].Mean += $share / $Samples.Count
      $seen[$key].Highest = [math]::Max($seen[$key].Highest, $share)
    }
  }
  $seen.Values | Sort-Object @{ Expression = 'Mean'; Descending = $true }, Name, Id
}

# The commit and the state of the repository the game is in, as text lines.
function Get-TreeState {
  try {
    $sha = git --no-optional-locks -C $Game rev-parse --short HEAD 2>&1
    if ($LASTEXITCODE) { return "commit: not known ($sha)" }
    $branch = git --no-optional-locks -C $Game branch --show-current
    $changes = @(git --no-optional-locks -C $Game status --porcelain 2>&1)
    if ($LASTEXITCODE) { return "commit $sha on $branch, tree: not known ($changes)" }
    if (-not $changes.Count) { return "commit $sha on $branch, tree: clean" }
    "commit $sha on $branch, tree: NOT clean:"
    $changes | ForEach-Object { "  $_" }
  } catch { "commit: not known ($_)" }
}

# Counts the log's lines with an error, a warning (Godot 4.8 prints Jolt's
# contact and body-pair limits as warnings) or too many shader instances, and
# copies them to the summary.
function Write-Problems([string[]]$Lines) {
  $most = 40
  $found = @(for ($at = 0; $at -lt $Lines.Count; $at++) {
      if ($Lines[$at] -cmatch 'ERROR|WARNING|Too many instances') { '  line {0}: {1}' -f ($at + 1), $Lines[$at] }
    })
  Write-Note ('lines in the log with ERROR: {0}, with WARNING: {1}, with "Too many instances": {2}' -f `
      @($Lines -cmatch 'ERROR').Count, @($Lines -cmatch 'WARNING').Count, @($Lines -cmatch 'Too many instances').Count)
  $found | Select-Object -First $most | ForEach-Object { Write-Note $_ }
  if ($found.Count -gt $most) { Write-Note "  $($found.Count - $most) more left out: see the log" }
}

function Get-Renderers { @(Get-Process | Where-Object { $_.ProcessName -match 'godot|blender' }) }

# Waits, without a limit, until no Godot or Blender process runs.
function Wait-Renderers {
  $told = [datetime]::MinValue
  while ($others = Get-Renderers) {
    if (((Get-Date) - $told).TotalSeconds -ge 60) {
      Write-Note ('{0:HH:mm:ss} waiting: {1}' -f (Get-Date), (($others | ForEach-Object { "$($_.ProcessName) ($($_.Id))" }) -join ', '))
      $told = Get-Date
    }
    Start-Sleep -Seconds 2
  }
}

# Waits until the machine is quiet, and returns the samples that say so; $null
# when it is not within $WaitMinutes of the first sample.
function Wait-Quiet {
  $first = $null
  while ($true) {
    Wait-Renderers
    if (-not $first) { $first = Get-Date }
    $samples = @()
    for ($i = 0; $i -lt $QuietSamples; $i++) {
      $from = Get-Date
      $samples += Read-Share 0
      Wait-Second $from
    }
    $shares = [double[]]@($samples.Share)
    $mean = ($shares | Measure-Object -Average).Average
    $quiet = $mean -lt $QuietShare
    Write-Note ('{0:HH:mm:ss} before the run: {1}: {2}' -f (Get-Date), (Format-Shares $shares), ($quiet ? 'quiet' : "not under $QuietShare %"))
    # One may have started during the samples.
    if ($quiet -and -not (Get-Renderers)) { return $samples }
    if (((Get-Date) - $first).TotalMinutes -ge $WaitMinutes) {
      if ($quiet) { continue }
      Write-Note "not quiet within $WaitMinutes minutes. The five processes that use the most, over the last $QuietSamples samples:"
      $samples.Busy | Group-Object IDProcess | ForEach-Object {
        [pscustomobject]@{ Name = ($_.Group[0].Name -replace '#\d+$', ''); Id = $_.Name
          Share = ($_.Group | Measure-Object PercentProcessorTime -Sum).Sum / [Environment]::ProcessorCount / $QuietSamples }
      } | Sort-Object Share -Descending | Select-Object -First 5 | ForEach-Object { Write-Note ('  {0} ({1}): {2:n1} %' -f $_.Name, $_.Id, $_.Share) }
      return $null
    }
  }
}

$Out = (New-Item -ItemType Directory -Force $Out).FullName
$summary = Join-Path $Out "$Name-summary.txt"
$Game = (Resolve-Path -LiteralPath $Game).Path
if (-not $TestCommand -and -not (Test-Path -LiteralPath (Join-Path $Game 'project.godot'))) { throw "$Game is not a game folder: no project.godot" }
foreach ($i in 1..$Runs) {
  foreach ($kind in '.log', '.csv', '-processes.txt', '-busy.csv') {
    if (Test-Path -LiteralPath (Join-Path $Out "$Name-$i$kind")) { throw "$Name-$i$kind is already in ${Out}: no run is made again. Give another -Name or -Out." }
  }
}

if (-not $TestCommand -and -not ($Godot -and (Test-Path -LiteralPath $Godot))) { throw 'Give -Godot, or set GODOT, to the path of Godot''s console program.' }
if ($TestCommand) {
  $exe = $TestCommand; $arguments = $TestArguments
} else {
  $exe = $Godot
  $arguments = "--path . --resolution 1600x900 $Scene"
  if ($ExtraArgs.Count) { $arguments += ' -- ' + (($ExtraArgs | ForEach-Object { $_ -match '^[^"\s]+$|"' ? $_ : "`"$_`"" }) -join ' ') }
}
if ($ShowOnly) { "in ${Game}: `"$exe`" $arguments"; exit 0 }
$boot = (Get-CimInstance Win32_OperatingSystem).LastBootUpTime
$failed = 0

foreach ($i in 1..$Runs) {
  $tag = "$Name-$i"
  $log = Join-Path $Out "$tag.log"
  $csv = Join-Path $Out "$tag.csv"
  $busyCsv = Join-Path $Out "$tag-busy.csv"
  Write-Note "== $tag"
  $before = Wait-Quiet
  if (-not $before) { Write-Note "$tag not started"; exit 1 }
  $processes = @(Measure-Processes $before)
  Set-Content -LiteralPath (Join-Path $Out "$tag-processes.txt") -Encoding utf8 -Value (@(
      "Every process seen in the $($before.Count) samples before ${tag}, $($processes.Count) of them, with its share of the machine's threads."
      'mean %  highest %  name (id)'
    ) + @($processes | ForEach-Object { '{0,6:n2}  {1,9:n2}  {2} ({3})' -f $_.Mean, $_.Highest, $_.Name, $_.Id }))
  Write-Note 'the ten processes that used the most in those samples:'
  $processes | Select-Object -First 10 | ForEach-Object { Write-Note ('  {0} ({1}): mean {2:n1} %, highest {3:n1} %' -f $_.Name, $_.Id, $_.Mean, $_.Highest) }

  # Through cmd, so that both streams go to one log in their order.
  $line = "/d /s /c `"`"$exe`" $arguments > `"$log`" 2>&1`""
  $process = Start-Process -FilePath $env:ComSpec -ArgumentList $line -WorkingDirectory $Game -NoNewWindow -PassThru
  $null = $process.Handle # Keeps the exit code readable.
  $started = $process.StartTime
  Write-Note ('{0:yyyy-MM-dd HH:mm:ss} started (the machine: {1:yyyy-MM-dd HH:mm:ss}): "{2}" {3}' -f $started, $boot, $exe, $arguments)
  Set-Content -LiteralPath $csv -Value 'time,seconds,share,counter_error,run_ids' -Encoding utf8
  Set-Content -LiteralPath $busyCsv -Value 'time,seconds,name,id,share' -Encoding utf8
  $rows = @()
  $told = $started
  while (-not $process.HasExited) {
    $from = Get-Date
    # A sample that fails must not lose the run.
    try {
      $sample = Read-Share $process.Id
      $row = [pscustomobject]@{ Seconds = ($sample.At - $started).TotalSeconds; Share = [double]$sample.Share }
      $rows += $row
      Add-Content -LiteralPath $csv -Encoding utf8 -Value ('{0:yyyy-MM-ddTHH:mm:ss.fff},{1:f2},{2:f1},{3},{4}' -f `
          $sample.At, $row.Seconds, $row.Share, ($row.Share -gt 100 ? 1 : 0), ($sample.Run -join ' '))
      Add-Content -LiteralPath $busyCsv -Encoding utf8 -Value @($sample.Busy | Sort-Object PercentProcessorTime -Descending | Select-Object -First 5 | ForEach-Object {
          '{0:yyyy-MM-ddTHH:mm:ss.fff},{1:f2},"{2}",{3},{4:f1}' -f $sample.At, $row.Seconds, (Get-PlainName $_), $_.IDProcess, (Get-ShareOf $_) })
    } catch {
      Write-Note "a sample failed: $_"
    }
    # A run that does not end is told, never stopped.
    if (((Get-Date) - $told).TotalSeconds -ge 60) {
      $told = Get-Date
      try { $last = Get-Content -LiteralPath $log -Tail 1 -Encoding utf8 } catch { $last = "not read: $_" }
      Write-Note ('{0:HH:mm:ss} still running after {1:n0} s; the log''s last line: {2}' -f $told, ($told - $started).TotalSeconds, ($last ? $last : '(nothing yet)'))
    }
    Wait-Second $from
  }
  $process.WaitForExit()
  $code = $process.ExitCode
  if ($code -ne 0) { $failed++ }

  $text = @(Get-Content -LiteralPath $log -Encoding utf8)
  $loaded = [regex]::Match("$($text -match '^load: ' | Select-Object -First 1)", '^load: ([\d.]+) s')
  Write-Note ('{0:HH:mm:ss} ended, exit code {1}, {2:n1} s' -f (Get-Date), $code, ($process.ExitTime - $started).TotalSeconds)
  Write-Problems $text
  # After the run: before a cold run, git would read the tree's files first.
  Get-TreeState | ForEach-Object { Write-Note $_ }
  if ($loaded.Success) {
    $load = [double]::Parse($loaded.Groups[1].Value, [Globalization.CultureInfo]::InvariantCulture)
    Write-Note ('others over the load, {0:n2} s: {1}' -f $load, (Format-Shares ([double[]]@($rows | Where-Object Seconds -le $load | ForEach-Object Share))))
  } else {
    Write-Note 'no load line in the log: the load''s share is not known'
  }
  Write-Note "others over the whole run: $(Format-Shares ([double[]]@($rows | ForEach-Object Share)))"
}
exit ($failed ? 2 : 0)
