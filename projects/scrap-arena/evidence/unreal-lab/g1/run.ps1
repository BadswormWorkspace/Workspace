#Requires -Version 7
<#
Builds, packages and plays the throwaway project of gate G1 of the Unreal
laboratory (issue #370), and checks every run. Only in a window agreed with the
producer: it loads the processor and the disk fully.

  -Stage       build, package, play, or all of them in order
  -Engine      the folder UE_5.8; without it, the one registered for this user
  -Only        names of the runs to play; without it, every run
  -Torque, -Spring  passed to the program, for the few tries the plan allows
  -CapMinutes  after this long it stops what it started and says what is missing
  -ShowOnly    prints every command and starts nothing

It writes under .superpowers/g1/, which Git ignores: the copy of the project
(p), the engine's cache (ddc), the packages (a) and the results. The engine's own
tools also write in the engine's folder (README.md lists where). It stops only
the processes it started.
#>
param(
  [ValidateSet('all', 'build', 'package', 'play')] [string]$Stage = 'all',
  [string]$Engine = '',
  [string[]]$Only = @(),
  [double]$Torque = 0,
  [double]$Spring = 0,
  [ValidateRange(1, 240)] [int]$CapMinutes = 60,
  [switch]$ShowOnly
)
$ErrorActionPreference = 'Stop'
[Threading.Thread]::CurrentThread.CurrentCulture = [Globalization.CultureInfo]::InvariantCulture

$repo = (Resolve-Path -LiteralPath "$PSScriptRoot/../../../../..").Path
$work = Join-Path $repo '.superpowers/g1'
$project = Join-Path $work 'p'
$uproject = Join-Path $project 'LabG1.uproject'
$archive = Join-Path $work 'a'
$results = Join-Path $work "results/$(Get-Date -Format 'yyyyMMdd-HHmmss')"
$deadline = (Get-Date).AddMinutes($CapMinutes)
$times = [Collections.Generic.List[string]]::new()

if (-not $Engine) {
  $builds = Get-ItemProperty 'HKCU:\Software\Epic Games\Unreal Engine\Builds' -ErrorAction SilentlyContinue
  $Engine = $builds.'5.8'
}
if (-not $Engine -or -not (Test-Path -LiteralPath (Join-Path $Engine 'Engine/Build/Build.version'))) {
  throw 'Give -Engine, the folder UE_5.8.'
}
$version = Get-Content -Raw (Join-Path $Engine 'Engine/Build/Build.version') | ConvertFrom-Json
$found = '{0}.{1}.{2}' -f $version.MajorVersion, $version.MinorVersion, $version.PatchVersion
if ($found -ne '5.8.4') { throw "the engine is $found, and the gate is for 5.8.4" }
$batch = Join-Path $Engine 'Engine/Build/BatchFiles'

$physics = @('-nullrhi', '-unattended', '-nosound', '-UseFixedTimeStep', '-FPS=60')
$drawn = @('-windowed', '-ResX=1600', '-ResY=900', '-unattended', '-nosound', '-UseFixedTimeStep', '-FPS=60')
$async = '-ini:Engine:[/Script/Engine.PhysicsSettings]:bTickPhysicsAsync=True'
$runs = @(
  @{ Name = 'drive'; Config = 'Development'; Scenario = 'drive'; Mass = 320; Extra = $physics; Gate = $true }
  @{ Name = 'remove'; Config = 'Development'; Scenario = 'remove'; Mass = 320; Extra = $physics; Gate = $true }
  @{ Name = 'drive-async'; Config = 'Development'; Scenario = 'drive'; Mass = 320; Extra = $physics + $async; Gate = $true }
  @{ Name = 'remove-async'; Config = 'Development'; Scenario = 'remove'; Mass = 320; Extra = $physics + $async; Gate = $true }
  @{ Name = 'drive-heavy'; Config = 'Development'; Scenario = 'drive'; Mass = 2000; Extra = $physics; Gate = $false }
  @{ Name = 'drive-450'; Config = 'Development'; Scenario = 'drive'; Mass = 450; Extra = $physics; Gate = $false }
  @{ Name = 'remove-450'; Config = 'Development'; Scenario = 'remove'; Mass = 450; Extra = $physics; Gate = $false }
  @{ Name = 'drive-450-async'; Config = 'Development'; Scenario = 'drive'; Mass = 450; Extra = $physics + $async; Gate = $false }
  @{ Name = 'remove-450-async'; Config = 'Development'; Scenario = 'remove'; Mass = 450; Extra = $physics + $async; Gate = $false }
  @{ Name = 'burst'; Config = 'Development'; Scenario = 'burst'; Mass = 320; Extra = $physics; Gate = $false }
  @{ Name = 'ship-drive'; Config = 'Shipping'; Scenario = 'drive'; Mass = 320; Extra = $physics; Gate = $true }
  @{ Name = 'ship-remove'; Config = 'Shipping'; Scenario = 'remove'; Mass = 320; Extra = $physics; Gate = $true }
  @{ Name = 'seen'; Config = 'Development'; Scenario = 'drive'; Mass = 320; Extra = $drawn; Gate = $false }
)
# pwsh -File hands over 'drive,remove' as one string.
$Only = @($Only -split ',' | Where-Object { $_ })
if ($Only) {
  $unknown = $Only | Where-Object { $_ -notin $runs.Name }
  if ($unknown) { throw "no such run: $($unknown -join ', ')" }
  $runs = @($runs | Where-Object { $_.Name -in $Only })
}

# Runs one program to its end, or to the time it may take, and returns its exit
# code; 'timeout' when it was stopped. The arguments are quoted here where needed.
function Invoke-Step([string]$Name, [string]$File, [string[]]$Arguments, [string]$Log, [double]$Minutes) {
  $line = ($Arguments | ForEach-Object { $_ -match '\s' ? "`"$_`"" : $_ }) -join ' '
  if ($ShowOnly) { Write-Host "[$Name] $File $line"; return 0 }
  $left = [Math]::Min($Minutes, ($deadline - (Get-Date)).TotalMinutes)
  if ($left -le 0) { Write-Host "[$Name] not started: the window is over"; return 'timeout' }
  Write-Host "[$Name] started, at most $([Math]::Ceiling($left)) minutes"
  $watch = [Diagnostics.Stopwatch]::StartNew()
  $process = Start-Process -FilePath $File -ArgumentList $line -NoNewWindow -PassThru -RedirectStandardOutput $Log -RedirectStandardError "$Log.err"
  $null = $process.Handle  # without it the exit code is lost
  $ended = $process.WaitForExit([int]($left * 60000))
  if (-not $ended) { taskkill /PID $process.Id /T /F | Out-Null }
  $code = $ended ? $process.ExitCode : 'timeout'
  $times.Add(('| {0} | {1:n1} | {2} |' -f $Name, $watch.Elapsed.TotalMinutes, $code))
  Write-Host ('[{0}] exit code {1}, {2:n1} minutes' -f $Name, $code, $watch.Elapsed.TotalMinutes)
  return $code
}

function Write-Summary([string[]]$Rows) {
  $lines = @('# Gate G1, one series', '', "- engine: $found, changelist $($version.Changelist)", "- commit: $(git -C $repo rev-parse --short HEAD)",
    "- torque: $($Torque ? $Torque : 'default'), spring: $($Spring ? $Spring : 'default')", '', '| step | minutes | exit code |', '|---|---|---|') + $times
  if ($Rows) { $lines += @('', '| run | counts | result | why not | figures |', '|---|---|---|---|---|') + $Rows }
  Set-Content -LiteralPath (Join-Path $results 'summary.md') -Value $lines -Encoding utf8
  Write-Host "summary: $(Join-Path $results 'summary.md')"
}

if (-not $ShowOnly) {
  # Unreal's build tools run inside dotnet, so their name is in the command line.
  $busy = Get-CimInstance Win32_Process | Where-Object { $_.Name -match '^(godot|blender|UnrealEditor|UnrealBuildTool|AutomationTool|ShaderCompileWorker)' -or
    ($_.Name -eq 'dotnet.exe' -and $_.CommandLine -match 'UnrealBuildTool|AutomationTool') }
  if ($busy) { throw "the machine is in use: $(($busy.Name | Sort-Object -Unique) -join ', ')" }
  foreach ($letter in 'C', 'D') {
    $free = (Get-PSDrive $letter).Free / 1GB
    if ($free -lt 30) { throw ('{0}: has {1:n0} GB free, 30 needed' -f $letter, $free) }
  }
  New-Item -ItemType Directory -Force $work, $results, $archive, $project | Out-Null
  $ignore = Join-Path $repo '.superpowers/.gitignore'
  if (-not (Test-Path -LiteralPath $ignore)) { Set-Content -LiteralPath $ignore -Value '*' }
}

$cacheBefore = [Environment]::GetEnvironmentVariable('UE-LocalDataCachePath')
try {
  # For this process and what it starts, not for the user.
  [Environment]::SetEnvironmentVariable('UE-LocalDataCachePath', (Join-Path $work 'ddc'))

  if ($Stage -in 'all', 'build') {
    if (-not $ShowOnly) {
      Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'project/LabG1.uproject') -Destination $uproject
      foreach ($part in 'Config', 'Source') {
        robocopy (Join-Path $PSScriptRoot "project/$part") (Join-Path $project $part) /MIR /NJH /NJS /NDL /NFL | Out-Null
        if ($LASTEXITCODE -ge 8) { throw "copying $part failed" }
      }
    }
    $code = Invoke-Step 'build' (Join-Path $batch 'Build.bat') @('LabG1Editor', 'Win64', 'Development', "-Project=$uproject", '-WaitMutex', '-NoHotReload') (Join-Path $results 'build.txt') 30
    if ($code -ne 0) { Write-Summary; throw "the build failed: $(Join-Path $results 'build.txt')" }
  }

  if ($Stage -in 'all', 'package') {
    foreach ($config in 'Development', 'Shipping') {
      $code = Invoke-Step "package-$config" (Join-Path $batch 'RunUAT.bat') @('BuildCookRun', "-project=$uproject", '-platform=Win64', "-clientconfig=$config",
        '-build', '-cook', '-stage', '-pak', '-archive', "-archivedirectory=$(Join-Path $archive $config)", '-nocompileeditor', '-noP4', '-unattended', '-utf8output') (Join-Path $results "package-$config.txt") 40
      if ($code -ne 0) { Write-Summary; throw "packaging $config failed: $(Join-Path $results "package-$config.txt")" }
    }
  }

  if ($Stage -in 'all', 'play') {
    $rows = @()
    foreach ($run in $runs) {
      $folder = Join-Path $results $run.Name
      $binary = $run.Config -eq 'Shipping' ? 'LabG1-Win64-Shipping.exe' : 'LabG1.exe'
      $program = Join-Path $archive "$($run.Config)/Windows/LabG1/Binaries/Win64/$binary"
      $arguments = @("-G1Scenario=$($run.Scenario)", "-G1Out=$folder", "-G1Mass=$($run.Mass)", "-abslog=$(Join-Path $folder 'game.log')") + $run.Extra
      if ($Torque) { $arguments += "-G1Torque=$Torque" }
      if ($Spring) { $arguments += "-G1Spring=$Spring" }
      if ($run.Name -eq 'seen') { $arguments += "-G1Shot=$(Join-Path $folder 'seen.png')" }
      if (-not $ShowOnly) {
        if (-not (Test-Path -LiteralPath $program)) { throw "no package: $program" }
        New-Item -ItemType Directory -Force $folder | Out-Null
      }
      $code = Invoke-Step $run.Name $program $arguments (Join-Path $folder 'output.txt') 5
      if ($ShowOnly) { continue }

      # A Shipping program writes no log; the checker wants the file all the same.
      if ($run.Config -eq 'Shipping') { New-Item -ItemType File -Force (Join-Path $folder 'game.log') | Out-Null }
      $text = node (Join-Path $PSScriptRoot 'check.mjs') $folder $run.Mass | Out-String
      Set-Content -LiteralPath (Join-Path $folder 'check.json') -Value $text -Encoding utf8
      $check = $text | ConvertFrom-Json
      # Passed only when the checker says so: a checker that stops says nothing.
      $why = @($check.failures | Where-Object { $_ })
      if ($check.passed -ne $true -and -not $why) { $why = @('the checker gave no answer') }
      if ($code -ne 0) { $why = @("exit code $code") + $why }
      $rows += '| {0} | {1} | {2} | {3} | {4} |' -f $run.Name, ($run.Gate ? 'yes' : 'no'), ($why ? 'FAILED' : 'passed'),
        (($why -join '; ') -replace '\|', '/'), ($check.figures | ConvertTo-Json -Compress -Depth 5)
      Write-Host "[$($run.Name)] $($why ? "FAILED: $($why -join '; ')" : 'passed')"
    }
    if (-not $ShowOnly) { Write-Summary $rows }
  } elseif (-not $ShowOnly) { Write-Summary }
} finally {
  [Environment]::SetEnvironmentVariable('UE-LocalDataCachePath', $cacheBefore)
}
