#Requires -Version 7
<#
The graphics baseline of Scrap Arena (issue #219), on one machine, in one
command. The same series runs on the reference PC and on the laptop, on a
pinned commit, so before and after compare the same scenario.

  -Commit       the commit measured; without it, 0a2c1aa, the build that passed
                the scale gate of #65. To compare a fix, run the series once on
                the commit before it and once on the fix
  -Godot        Godot 4.8's console program; without it, the GODOT variable's,
                or the one under LOCALAPPDATA/Programs/Godot/4.8-stable
  -Setup        makes the pinned checkout and imports it, then stops. Run it
                before the measuring window: it is not a measurement. Where the
                commit has an asset manifest, it first restores the assets from
                the store (npm run assets -- restore; docs/asset-store), which
                the machine must have
  -Out          the output folder; without it, one named after the GPU and time
  -Runs         runs of each set, except the cold one
  -ShowOnly     prints the command of each run and starts nothing
  -MaxGpuShare  the GPU's mean use, in percent, above which nothing starts

Claude sessions may stay open, idle, with no message sent to any during the
series (the owner, 2026-12-31); their number goes into machine.txt. Before the
series the GPU must be free. Each run then waits for a quiet CPU as the gate's
runner (gate_runs.ps1) does, which records the others' share. The sets:

  scale-cold   the scale bench once, first: after a restart, the cold load
  check        a short rendered run through the probe, which must give GPU times
  scale        the scale bench, plain: the numbers to read beside the gate's
  scale-probe  the same through render_probe.gd: CPU, GPU, draws, memory
  fight        the district's fight bench with its enemies, plain
  fight-probe  the same through the probe
  drive        the fight bench with driving and ramming, plain
  drive-probe  the same through the probe

nvidia-smi samples the GPU beside each run. summarize.ps1 then writes
summary.md in the output folder.
#>
param(
  [ValidatePattern('^[0-9a-f]{7,40}$')] [string]$Commit = '0a2c1aa',
  [string]$Godot = $env:GODOT,
  [switch]$Setup,
  [string]$Out = '',
  [ValidateRange(1, 10)] [int]$Runs = 3,
  [switch]$ShowOnly,
  [double]$MaxGpuShare = 10
)
$ErrorActionPreference = 'Stop'
[Threading.Thread]::CurrentThread.CurrentCulture = [Globalization.CultureInfo]::InvariantCulture

$short = $Commit.Substring(0, 7)
$repo = (Resolve-Path -LiteralPath "$PSScriptRoot/../../../..").Path
$checkout = Join-Path $repo ".superpowers/baseline/game-$short"
$game = Join-Path $checkout 'projects/scrap-arena/game'
$runner = Join-Path $checkout 'projects/scrap-arena/evidence/cubes-stage-2/gate_runs.ps1'
$probe = (Join-Path $PSScriptRoot 'render_probe.gd') -replace '\\', '/'

if (-not $Godot) { $Godot = "$env:LOCALAPPDATA/Programs/Godot/4.8-stable/Godot_v4.8-stable_win64_console.exe" }
if (-not $ShowOnly -and -not (Test-Path -LiteralPath $Godot)) {
  throw 'Give -Godot, or set GODOT, to the path of Godot''s console program.'
}

if ($Setup) {
  if (-not (Test-Path -LiteralPath $checkout)) {
    git -C $repo cat-file -e "$Commit^{commit}" 2>$null
    if ($LASTEXITCODE) { git -C $repo fetch origin }
    New-Item -ItemType Directory -Force (Split-Path $checkout) | Out-Null
    $ignore = Join-Path $repo '.superpowers/.gitignore'
    if (-not (Test-Path -LiteralPath $ignore)) { Set-Content -LiteralPath $ignore -Value '*' }
    git -C $repo worktree add --detach $checkout $Commit
    if ($LASTEXITCODE) { throw "no checkout of $Commit at $checkout" }
  }
  if (Test-Path -LiteralPath (Join-Path $checkout 'assets.manifest')) {
    Push-Location -LiteralPath $checkout
    try { node scripts/asset-store/store.mjs restore } finally { Pop-Location }
    if ($LASTEXITCODE) { throw 'assets missing or different: nothing imported' }
  }
  & $Godot --headless --path $game --import
  if ($LASTEXITCODE) { throw "the import failed, exit code $LASTEXITCODE" }
  "ready: $checkout"
  exit 0
}

if (-not (Test-Path -LiteralPath $runner)) { throw "no pinned checkout at ${checkout}: run with -Setup first" }

$gpuName = 'unknown-gpu'
if (-not $ShowOnly) {
  $head = git -C $checkout rev-parse HEAD
  if (-not $head.StartsWith($Commit.ToLower())) { throw "$checkout is at $head, not $Commit" }
  if (git -C $checkout status --porcelain) { throw "$checkout is not clean" }
  if (-not (Test-Path -LiteralPath (Join-Path $game '.godot'))) { throw 'the checkout is not imported: run with -Setup first' }
  $shares = foreach ($i in 1..10) {
    [double](@(nvidia-smi --query-gpu=utilization.gpu --format=csv,noheader,nounits)[0])
    Start-Sleep -Seconds 1
  }
  $mean = ($shares | Measure-Object -Average).Average
  if ($mean -gt $MaxGpuShare) {
    throw ('the GPU is in use: {0:n0} % on average over 10 s. Stop ComfyUI and whatever else draws.' -f $mean)
  }
  $gpuName = @(nvidia-smi --query-gpu=name --format=csv,noheader)[0]
}

if (-not $Out) {
  $slug = ($gpuName -replace 'NVIDIA|GeForce', '').Trim().ToLower() -replace '[^a-z0-9]+', '-'
  $Out = Join-Path $repo ".superpowers/baseline/results/$slug-$short-$(Get-Date -Format 'yyyyMMdd-HHmm')"
}
$Out = (New-Item -ItemType Directory -Force $Out).FullName

if (-not $ShowOnly) {
  # What the numbers were measured on; no user or computer name.
  $system = Get-CimInstance Win32_OperatingSystem
  $battery = @(Get-CimInstance Win32_Battery)
  Set-Content -LiteralPath (Join-Path $Out 'machine.txt') -Encoding utf8 -Value @(
    "gpu: $(@(nvidia-smi --query-gpu=name,memory.total,driver_version --format=csv,noheader)[0])"
    "cpu: $((Get-CimInstance Win32_Processor | Select-Object -First 1).Name)"
    'ram: {0:n1} GB' -f ($system.TotalVisibleMemorySize / 1MB)
    "windows: $($system.Version)"
    "processes named claude at the start: $(@(Get-Process -Name claude -ErrorAction SilentlyContinue).Count)"
    "power: $(powercfg /getactivescheme)"
    "battery: $($battery.Count ? "status $($battery[0].BatteryStatus) (2 is on mains), $($battery[0].EstimatedChargeRemaining) %" : 'none')"
    "commit: $Commit, resolution: 1600x900, started: $(Get-Date -Format 's')"
  )
}

$scale = 'res://scenes/scale_bench.tscn'
$district = 'res://scenes/district.tscn'
$fight = @('--bench=500', '--bench-frames=12000', '--enemies')
$drive = @('--bench=500', '--bench-frames=12000', '--bench-drive')
$sets = @(
  @{ Name = 'scale-cold'; Runs = 1; Scene = $scale; Extra = @(); Probe = $false }
  @{ Name = 'check'; Runs = 1; Scene = $district; Extra = @('--bench=500', '--bench-frames=200', '--enemies'); Probe = $true }
  @{ Name = 'scale'; Runs = $Runs; Scene = $scale; Extra = @(); Probe = $false }
  @{ Name = 'scale-probe'; Runs = $Runs; Scene = $scale; Extra = @(); Probe = $true }
  @{ Name = 'fight'; Runs = $Runs; Scene = $district; Extra = $fight; Probe = $false }
  @{ Name = 'fight-probe'; Runs = $Runs; Scene = $district; Extra = $fight; Probe = $true }
  @{ Name = 'drive'; Runs = $Runs; Scene = $district; Extra = $drive; Probe = $false }
  @{ Name = 'drive-probe'; Runs = $Runs; Scene = $district; Extra = $drive; Probe = $true }
)

$failed = @()
foreach ($set in $sets) {
  foreach ($i in 1..$set.Runs) {
    $tag = $set.Runs -gt 1 -or $set.Name -notin 'scale-cold', 'check' ? "$($set.Name)-$i" : $set.Name
    $arguments = @{ Out = $Out; Name = $tag; Godot = $Godot; Game = $game; Scene = $set.Scene; ExtraArgs = $set.Extra }
    if ($set.Probe) {
      $arguments.Scene = "-s `"$probe`""
      $arguments.ExtraArgs = @("--probe-scene=$($set.Scene)", "--probe-out=$(($Out -replace '\\', '/'))/$tag-frames.csv") + $set.Extra
    }
    if ($ShowOnly) { & $runner @arguments -ShowOnly; continue }

    # Redirected, not -f: nvidia-smi keeps -f lines in a buffer that stopping it loses.
    $sampler = Start-Process -FilePath 'nvidia-smi' -NoNewWindow -PassThru -RedirectStandardOutput (Join-Path $Out "$tag-gpu.csv") -ArgumentList (
      '--query-gpu=timestamp,utilization.gpu,memory.used,clocks.sm,temperature.gpu,power.draw --format=csv,noheader,nounits -lms 500')
    try {
      & $runner @arguments
      $code = $LASTEXITCODE
    } finally {
      if (-not $sampler.HasExited) { Stop-Process -Id $sampler.Id -Confirm:$false }
    }
    if ($code -eq 1) { throw "$tag not started: the series stops here; what ran is in $Out" }
    if ($code -ne 0) { $failed += $tag }

    if ($set.Name -eq 'check') {
      $frames = Join-Path $Out 'check-frames.csv'
      if (-not (Test-Path -LiteralPath $frames) -or -not (Import-Csv -LiteralPath $frames | Where-Object { [double]$_.render_gpu_ms -gt 0 } | Select-Object -First 1)) {
        throw "the probe gave no GPU time: see $Out/check-1.log. The series stops here."
      }
      # A laptop may draw with its processor's graphics instead.
      $adapter = Select-String -LiteralPath (Join-Path $Out 'check-1.log') -Pattern 'adapter: (.+)$' | Select-Object -First 1
      if (-not $adapter -or $adapter.Matches[0].Groups[1].Value.Trim() -ne $gpuName.Trim()) {
        throw "Godot did not draw with ${gpuName}: see $Out/check-1.log. The series stops here."
      }
    }
  }
}
if ($ShowOnly) { exit 0 }

& "$PSScriptRoot/summarize.ps1" -Folder $Out
if ($failed) { Write-Host "runs that did not end with 0: $($failed -join ', ')" }
"done: $Out"
exit ($failed ? 2 : 0)
