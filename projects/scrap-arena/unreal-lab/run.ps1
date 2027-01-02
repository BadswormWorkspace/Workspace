#Requires -Version 7
<#
Builds the Unreal trial of Scrap Arena (issue #398), plays its scenarios and
checks them against the same scenarios in the Godot game. Only in a window agreed
with the producer: the build loads the processor and the disk fully.

  -Stage       building   building-rules, build, then the building that falls by itself:
                          first the control, its whole ground storey gone at once, then
                          shot down three times unseen and once with pictures. It ends at
                          the first that does not pass. The default
               falls      the same without compiling; -Only control, falls, pictures or
                          timed for some of it. Only -Only timed measures the frames: it
                          starts on a quiet machine, records what else runs, and plays
                          until three runs count, six at most
               nudge      the building shot down eight times unseen in the editor's program: twice
                          as it is, six times with a push of 0.01 to 1 mm/s to what falls with
                          the first floor. Says whether so little changes the fall; needs the build
               model      brings the real heavy cannon into the project's copy, in place of its plain
                          boxes, and checks it: every piece in its place, not mirrored, with its
                          materials' names, and a hit that takes the same cubes as from boxes.
                          Leaves pictures; needs the build. -Only wheel brings in and checks the
                          wheel, without playing
               machines   both whole machines with their real shapes, as the plan of issue 495 says:
                          the tests of its rules, build, one import of every part, then the scene
                          with boxes, with the shapes and with boxes again, and the four criteria.
                          Leaves pictures. 30 minutes at most, and no new run after the 25th
               machines-rules  only the tests of that scene's rules, without Unreal
               first-scene-rules  only the tests of the first scene's state, what it waits for
                          and what it tells the HUD and the sounds (issue 485), and of taking
                          the turret (issue 545), without Unreal
               first-scene  the first scene that can be played (issue 545), by itself, in a window:
                          it is lost, played again, won and played again. Checks what it noted and
                          leaves pictures; needs the build. With -Timed no pictures: filling the
                          screen at 1920 x 1080, on a quiet machine, over and over until three
                          runs count, with the memory and the times of processor and card
               package    build, then the packaged game, as a player would get it, but with
                          its log. First it allows the plain material on our cubes. With -Shapes
                          it must have the real shapes, and play-first-scene.cmd is left beside
                          it, which opens the first scene on this computer
               crowd      many vehicles at once: 16, timed like the building, and 8 only if 16
                          are too many. -Only 32, 3 or 8 plays that many once, without a limit
               change     how long from changing one line to playing again, three times over.
                          Last of all: what it built is then out of date
               quiet      only says whether the machine is quiet enough to measure, and who
                          is at work. Starts nothing of Unreal; about half a minute
               building-rules  compiles and runs the tests of the rules of the building and of
                          the many vehicles, without Unreal and without the Godot game
               rules      compiles and runs the tests of the other rules; needs the reference
               reference  plays the scenarios in a copy of the Godot game, unseen
               build      builds the project for the editor
               try        plays every scenario in Unreal, unseen, and checks it
               seen       one scenario in a window, with screenshots
               play       opens the yard for a player; ends when they quit
               all        reference, rules, build, try
  -Drive       formula (the game's own), forces (our wheels on a loose body) or both
  -Only        names of the scenarios to try, 'round' for the round that plays
               itself; without it, every one
  -Packaged    plays the packaged game in place of the editor's program: for falls,
               crowd, try, seen, first-scene and play
  -Timed       for first-scene: measures it, see there
  -Cannon      for play: the vehicle has the heavy cannon from the start
  -First       for play: the first scene, with its beginning and its end
  -Shapes      for first-scene, package and play -First: both machines with their real shapes, in mira's
               colours. They come from an earlier -Stage machines, which brings them in
  -Models      the folder with the game's .glb files, which are not in Git and are only read;
               without it, the one of the main checkout
  -Engine      the folder UE_5.8; without it, the one registered for this user
  -Godot       the Godot 4.8 console program; without it, the usual place
  -CapMinutes  after this long it stops what it started and says what is missing
  -ShowOnly    prints every command and starts nothing

It writes under .superpowers/trial-4/, which Git ignores: the copies of the two
projects (p, game), the engine's cache (ddc), the reference and the results. The
engine's own tools also write in the engine's folder, as in gate G1. It stops
only the processes it started. What window 3 left in .superpowers/trial/ is only read,
for its cache, and never changed.
#>
param(
  [ValidateSet('building', 'falls', 'nudge', 'model', 'machines', 'machines-rules', 'first-scene-rules', 'first-scene', 'package', 'crowd', 'change', 'quiet', 'building-rules', 'all', 'rules', 'reference', 'build', 'try', 'seen', 'play')] [string]$Stage = 'building',
  [ValidateSet('both', 'formula', 'forces')] [string]$Drive = 'both',
  [string[]]$Only = @(),
  [string]$Models = '',
  [string]$Engine = '',
  [string]$Godot = "$env:LOCALAPPDATA/Programs/Godot/4.8-stable/Godot_v4.8-stable_win64_console.exe",
  [ValidateRange(1, 120)] [int]$CapMinutes = 60,
  [switch]$Cannon,
  [switch]$First,
  [switch]$Shapes,
  [switch]$Packaged,
  [switch]$Timed,
  [switch]$ShowOnly
)
$ErrorActionPreference = 'Stop'
[Threading.Thread]::CurrentThread.CurrentCulture = [Globalization.CultureInfo]::InvariantCulture

$repo = (Resolve-Path -LiteralPath "$PSScriptRoot/../../..").Path
$work = Join-Path $repo '.superpowers/trial-4'
$oldCache = Join-Path $repo '.superpowers/trial/ddc'
$project = Join-Path $work 'p'
$uproject = Join-Path $project 'ScrapTrial.uproject'
$game = Join-Path $work 'game'
$reference = Join-Path $work 'reference'
$results = Join-Path $work "results/$(Get-Date -Format 'yyyyMMdd-HHmmss')-$Stage"
$rules = Join-Path $PSScriptRoot 'project/Source/ScrapTrial/Rules'
$scenarioFile = Join-Path $PSScriptRoot 'scenarios.json'
# The plan of this stage gives it less.
if ($Stage -eq 'machines') { $CapMinutes = [Math]::Min($CapMinutes, 30) }
$deadline = (Get-Date).AddMinutes($CapMinutes)
$lastStart = (Get-Date).AddMinutes(25)
$times = [Collections.Generic.List[string]]::new()

$wants = { param($name) $Stage -eq $name -or ($Stage -eq 'all' -and $name -in 'reference', 'rules', 'build', 'try') -or ($Stage -eq 'building' -and $name -in 'building-rules', 'build') -or ($Stage -eq 'package' -and $name -eq 'build') -or ($Stage -eq 'machines' -and $name -in 'machines-rules', 'build') }

# pwsh -File hands over 'whole,turn' as one string.
$Only = @($Only -split ',' | Where-Object { $_ })
# The round is a player's: the Godot game has no reference for it.
$scenarios = $Stage -in 'building', 'falls' ? @('control', 'falls', 'pictures', 'timed') : $Stage -eq 'crowd' ? @('8', '16', '32', '3') : $Stage -eq 'model' ? @('heavy_cannon', 'wheel') : @((Get-Content -Raw -LiteralPath $scenarioFile | ConvertFrom-Json).scenarios.name) + 'round'
$unknown = @($Only | Where-Object { $_ -notin $scenarios })
if ($unknown) { throw "no such scenario: $($unknown -join ', ')" }
if ($Only) { $scenarios = @($scenarios | Where-Object { $_ -in $Only }) }

if (-not $Engine) {
  $builds = Get-ItemProperty 'HKCU:\Software\Epic Games\Unreal Engine\Builds' -ErrorAction SilentlyContinue
  $Engine = $builds.'5.8'
}
if (-not $Engine -or -not (Test-Path -LiteralPath (Join-Path $Engine 'Engine/Build/Build.version'))) { throw 'Give -Engine, the folder UE_5.8.' }
$version = Get-Content -Raw (Join-Path $Engine 'Engine/Build/Build.version') | ConvertFrom-Json
$found = '{0}.{1}.{2}' -f $version.MajorVersion, $version.MinorVersion, $version.PatchVersion
if ($found -ne '5.8.4') { throw "the engine is $found, and the trial is for 5.8.4" }
$editor = Join-Path $Engine 'Engine/Binaries/Win64/UnrealEditor-Cmd.exe'
$window = Join-Path $Engine 'Engine/Binaries/Win64/UnrealEditor.exe'
# Beside the package of window 5, in packaged/, which stays as it was played.
$archive = Join-Path $work 'packaged-demo'
$packagedGame = Join-Path $archive 'Windows/ScrapTrial/Binaries/Win64/ScrapTrial.exe'
if ($Packaged -and $Stage -notin 'falls', 'crowd', 'try', 'seen', 'first-scene', 'play') { throw "-Packaged is not for the stage $Stage" }
if ($Timed -and $Stage -ne 'first-scene') { throw "-Timed is not for the stage $Stage" }
# The editor's programs are told which project to play; the packaged game is the project.
$start = $Packaged ? @() : @($uproject, '-game')
if ($Packaged) { $editor = $window = $packagedGame }

# Runs one program to its end, or to the time it may take, and returns its exit
# code; 'timeout' when it was stopped. The arguments are quoted here where needed.
function Invoke-Step([string]$Name, [string]$File, [string[]]$Arguments, [string]$Log, [double]$Minutes) {
  $line = ($Arguments | ForEach-Object { $_ -match '\s' ? "`"$_`"" : $_ }) -join ' '
  if ($ShowOnly) { Write-Host "[$Name] $File $line"; return 0 }
  $left = [Math]::Min($Minutes, ($deadline - (Get-Date)).TotalMinutes)
  if ($left -le 0) { Write-Host "[$Name] not started: the window is over"; return 'timeout' }
  $watch = [Diagnostics.Stopwatch]::StartNew()
  $began = Get-Date
  $process = Start-Process -FilePath $File -ArgumentList $line -NoNewWindow -PassThru -RedirectStandardOutput $Log -RedirectStandardError "$Log.err"
  $null = $process.Handle  # without it the exit code is lost
  $ended = $process.WaitForExit([int]($left * 60000))
  if (-not $ended) { taskkill /PID $process.Id /T /F | Out-Null }
  $code = $ended ? $process.ExitCode : 'timeout'
  $times.Add(('| {0} | {1:n1} | {2} |' -f $Name, $watch.Elapsed.TotalSeconds, $code))
  Write-Host ('[{0}] exit code {1}, {2:n1} seconds' -f $Name, $code, $watch.Elapsed.TotalSeconds)
  Assert-NothingSent $began (@($Log) + @($Arguments -match '^-abslog=' -replace '^-abslog='))
  return $code
}

# Stops everything if the step just played sent something to Epic, or if that cannot be told. The program that sends ends
# after the editor does, and only then opens its session: it is waited for.
function Assert-NothingSent([datetime]$Since, [string[]]$RunLogs) {
  $until = (Get-Date).AddSeconds(15)
  while ((Get-Process -Name 'CrashReportClient*' -ErrorAction Ignore) -and (Get-Date) -lt $until) { Start-Sleep -Milliseconds 200 }
  if (Get-Process -Name 'CrashReportClient*' -ErrorAction Ignore) { throw 'the program that sends crash reports is still running: not known whether it sent anything' }
  $answer = node (Join-Path $PSScriptRoot 'tools/check-sending.mjs') (Join-Path $env:LOCALAPPDATA 'CrashReportClient/Saved/Logs') $Since.ToUniversalTime().ToString('o') @RunLogs | Out-String | ConvertFrom-Json
  if ($answer.passed -ne $true) { throw "sending to Epic is not ruled out, nothing more is started: $(@($answer.failures) -join '; ')" }
}

# Starts to write down what the machine does, until Stop-Load.
function Start-Load([string]$Folder) {
  $stop = Join-Path $Folder 'load.stop'
  $recorder = Start-Process -FilePath (Get-Process -Id $PID).Path -NoNewWindow -PassThru -RedirectStandardError (Join-Path $Folder 'load.err') -ArgumentList @('-NoProfile', '-File',
    "`"$(Join-Path $PSScriptRoot 'tools/record-load.ps1')`"", '-Out', "`"$(Join-Path $Folder 'load.jsonl')`"", '-Stop', "`"$stop`"", '-Root', $PID)
  # Its first look takes a while: what it records must cover the start of the run too.
  $until = (Get-Date).AddSeconds(30)
  while (-not (Test-Path -LiteralPath (Join-Path $Folder 'load.jsonl'))) {
    if ($recorder.HasExited -or (Get-Date) -gt $until) { Stop-Load @{ process = $recorder; stop = $stop }; throw "the load is not recorded: $(Get-Content -Raw (Join-Path $Folder 'load.err'))" }
    Start-Sleep -Milliseconds 200
  }
  return @{ process = $recorder; stop = $stop }
}
function Stop-Load($Recorder) {
  Set-Content -LiteralPath $Recorder.stop -Value ''
  if (-not $Recorder.process.WaitForExit(10000)) { Stop-Process -Id $Recorder.process.Id -Force }
  Remove-Item -LiteralPath $Recorder.stop -ErrorAction Ignore
}

# Half a minute of looking. Says who is at work; nothing is measured until nobody is.
function Assert-Quiet {
  if ($ShowOnly) { Write-Host '[quiet] half a minute of tools/record-load.ps1, then node tools/check-load.mjs --quiet'; return }
  $folder = Join-Path $results 'quiet'
  New-Item -ItemType Directory -Force $folder | Out-Null
  $recorder = Start-Load $folder
  try { Start-Sleep -Seconds 30 } finally { Stop-Load $recorder }
  $answer = node (Join-Path $PSScriptRoot 'tools/check-load.mjs') --quiet (Join-Path $folder 'load.jsonl') | Out-String | ConvertFrom-Json
  if ($answer.passed -ne $true) { throw "the machine is not quiet: $($answer.failures -join '; ')" }
  Write-Host '[quiet] yes'
}

# Plays one scene over and over, with the load written down, until enough runs count: which do
# is check-load.mjs's to say, and it does not look at the frames for it. With -Once, one run.
function Measure-Runs([string]$Name, [string]$File, [string[]]$Scene, [switch]$Once) {
  Assert-Quiet
  $folders = @()
  do {
    $run = $Once ? $Name : "$Name-$($folders.Count + 1)"
    $folder = Join-Path $results $run
    $arguments = $start + $Scene + @('-nosound', '-unattended', "-TrialOut=$folder", "-abslog=$(Join-Path $folder 'game.log')")
    if ($ShowOnly) {
      $null = Invoke-Step $run $File $arguments (Join-Path $folder 'output.txt') 12
      Write-Host "[check] node tools/check-load.mjs $($Once ? '--once' : '--runs, after each run, until three count: four runs at least, six at most')"
      return @{}
    }
    New-Item -ItemType Directory -Force $folder | Out-Null
    $recorder = Start-Load $folder
    try { $code = Invoke-Step $run $File $arguments (Join-Path $folder 'output.txt') 12 } finally { Stop-Load $recorder }
    $folders += $folder
    $text = node (Join-Path $PSScriptRoot 'tools/check-load.mjs') ($Once ? '--once' : '--runs') @folders | Out-String
    Set-Content -LiteralPath (Join-Path $results "check-$Name.json") -Value $text -Encoding utf8
    $answer = $text | ConvertFrom-Json
    if (-not $Once) { Write-Host "[$run] $($run -in $answer.kept ? 'counts' : "does not count: $((@($answer.discarded) | Where-Object name -eq $run).why -join '; ')")" }
  } while ($answer.more -and $code -ne 'timeout')
  foreach ($one in $answer.building) { Write-Host "[$Name] the building, apart from the times: $one" }
  $passed = $answer.passed -eq $true
  # One run has no limit for its frames to pass: it is only measured.
  $word = $Once ? 'measured' : 'passed'
  Write-Host "[$Name] $($passed ? $word : "FAILED: $($answer.failures -join '; ')")"
  return @{
    holds = $answer.holds
    row = '| {0} | {1} | {2} | {3} |' -f $Name, ($passed ? $word : 'FAILED'), ((@($answer.failures) -join '; ') -replace '\|', '/'), (@{ holds = $answer.holds; counted = $answer.figures; not_counted = $answer.discarded; building = $answer.building } | ConvertTo-Json -Compress -Depth 6)
  }
}

# The folder with the game's models, and how each one's file is called in assets.manifest.
# The real shapes of both machines: 90 is the turn that -Stage machines measures as it brings them in.
function Get-Shapes {
  if (-not $Shapes) { return }
  if (-not $ShowOnly -and -not (Test-Path (Join-Path $project 'Content/Models/turret'))) { throw 'no shapes there: run -Stage machines first, which opens the editor' }
  return '-TrialModels=90', '-TrialColours'
}

# Where the sounds are, outside Git. Only the files that ScrapShow.cpp names are read.
function Get-Store { return ($env:BADSWORM_ASSETS ? $env:BADSWORM_ASSETS : (Join-Path (Split-Path (Split-Path (git -C $repo rev-parse --path-format=absolute --git-common-dir))) 'badsworm-assets')) -replace '\\', '/' }

# What a person's first scene is opened with, without the shapes.
function Get-FirstScene { return '-TrialFirstScene', '-novsync', "-TrialSounds=$(Get-Store)/files/projects/scrap-arena" }

function Get-Models { return ($Models ? $Models : (Join-Path (Split-Path (git -C $repo rev-parse --path-format=absolute --git-common-dir)) 'projects/scrap-arena/game/data/models')) -replace '\\', '/' }

# Brings parts into the project's copy, in one start: for each its name, its .glb and where to say what came in.
function Import-Parts([object[]]$Parts) {
  # Only what an earlier import left in the project's copy.
  foreach ($one in $Parts) {
    $before = Join-Path $project "Content/Models/$($one.part)"
    if (-not $ShowOnly -and (Test-Path -LiteralPath $before)) { Remove-Item -LiteralPath $before -Recurse }
  }
  $list = Join-Path $results 'import.json'
  if (-not $ShowOnly) { Set-Content -LiteralPath $list -Value (ConvertTo-Json -InputObject $Parts) -Encoding utf8NoBOM }
  $log = Join-Path $results 'import.txt'
  # Through the environment: the command line of the script is cut at the first space.
  try {
    [Environment]::SetEnvironmentVariable('SCRAP_MODEL_LIST', $list)
    $code = Invoke-Step 'import' $editor @($uproject, '-run=pythonscript', "-script=$((Join-Path $PSScriptRoot 'tools/import-model.py') -replace '\\', '/')", '-unattended', '-nosound', '-stdout', '-FullStdOutLogOutput') $log 10
  } finally { [Environment]::SetEnvironmentVariable('SCRAP_MODEL_LIST', $null) }
  if (-not $ShowOnly -and ($code -ne 0 -or -not (Select-String -LiteralPath $log -SimpleMatch "import-model: saved $($Parts.Count)" -Quiet))) { Stop-Here "not every part came in: $log" }
}

function Write-Summary([string[]]$Rows) {
  if ($ShowOnly) { return }
  $lines = @("# Unreal trial, stage $Stage", '', "- engine: $found, changelist $($version.Changelist)", "- commit: $(git -C $repo rev-parse --short HEAD)$((git -C $repo status --porcelain -- $PSScriptRoot) ? ', with changes not committed' : '')",
    '', '| step | seconds | exit code |', '|---|---|---|') + $times
  if ($Rows) { $lines += @('', '| scenario | result | why not | figures |', '|---|---|---|---|') + $Rows }
  Set-Content -LiteralPath (Join-Path $results 'summary.md') -Value $lines -Encoding utf8
  Write-Host "summary: $(Join-Path $results 'summary.md')"
}

# One line for what these files hold, to tell whether a build or a reference is theirs.
function Get-Print([string[]]$Paths) {
  $lines = Get-ChildItem -LiteralPath $Paths -Recurse -File | Sort-Object FullName | ForEach-Object { "$($_.Name) $((Get-FileHash -LiteralPath $_.FullName).Hash)" }
  $bytes = [Text.Encoding]::UTF8.GetBytes($lines -join "`n")
  return [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($bytes))
}
$sources = 'project/Source', 'project/Config', 'project/ScrapTrial.uproject' | ForEach-Object { Join-Path $PSScriptRoot $_ }
$inputs = 'scenarios.json', 'tools/reference.gd', 'tools/export-rules.mjs' | ForEach-Object { Join-Path $PSScriptRoot $_ }
$builtFrom = Join-Path $work 'built-from.txt'
$packagedFrom = Join-Path $work 'packaged-demo-from.txt'
$playedFrom = Join-Path $work 'played-from.txt'
# The Godot game is frozen and is not played again. What window 3 took from it still holds: since
# then only how far a blast reaches was added to the exporter, and no scripted drive has one.
$oldReference = Join-Path $repo '.superpowers/trial/reference'
$oldPrint = '09F55D5EEF6C2577C120E3C23D2E938E208FA76E4B0F0C4FE3DFD8BAF4BE0229'
$oldPlayed = Join-Path $repo '.superpowers/trial/played-from.txt'
if ($Stage -eq 'try' -and -not (Test-Path -LiteralPath $playedFrom) -and (Test-Path -LiteralPath $oldPlayed) -and
  (Get-Content -Raw -LiteralPath $oldPlayed).Trim() -eq $oldPrint -and (Get-Print $inputs) -eq 'A6FBF6BDEC132918215D95AD03246E2BB149F54E56967A0E72827D5EF4CFCDB7') {
  Write-Host "the reference is window 3's: $oldReference"
  $reference = $oldReference
  $playedFrom = $null
}

function Assert-Current([string]$Stamp, [string[]]$Paths, [string]$Again) {
  if ($ShowOnly -or -not $Stamp) { return }
  if (-not (Test-Path -LiteralPath $Stamp) -or (Get-Content -Raw -LiteralPath $Stamp).Trim() -ne (Get-Print $Paths)) { throw "out of date: run -Stage $Again first" }
}

function Stop-Here([string]$Why) { Write-Summary; throw $Why }

if (-not $ShowOnly) {
  # Unreal's build tools run inside dotnet, so their name is in the command line.
  $busy = Get-CimInstance Win32_Process | Where-Object { $_.Name -match '^(godot|blender|UnrealEditor|UnrealBuildTool|AutomationTool|ShaderCompileWorker)' -or
    ($_.Name -eq 'dotnet.exe' -and $_.CommandLine -match 'UnrealBuildTool|AutomationTool') }
  if ($busy) { throw "the machine is in use: $(($busy.Name | Sort-Object -Unique) -join ', ')" }
  foreach ($letter in 'C', 'D') {
    $free = (Get-PSDrive $letter).Free / 1GB
    if ($free -lt 30) { throw ('{0}: has {1:n0} GB free, 30 needed' -f $letter, $free) }
  }
  New-Item -ItemType Directory -Force $work, $results, $project | Out-Null
  $ignore = Join-Path $repo '.superpowers/.gitignore'
  if (-not (Test-Path -LiteralPath $ignore)) { Set-Content -LiteralPath $ignore -Value '*' }
  node (Join-Path $PSScriptRoot 'tools/export-rules.mjs') --check
  if ($LASTEXITCODE -ne 0) { throw 'the exported rules are out of date' }
  node (Join-Path $PSScriptRoot 'tools/export-pieces.mjs') --check
  if ($LASTEXITCODE -ne 0) { throw 'the exported pieces are out of date' }
}

# Compiles one program of tests with all the rules, and runs it.
function Test-Rules([string]$Name, [string]$Main, [string]$Argument) {
  $vswhere = "${env:ProgramFiles(x86)}/Microsoft Visual Studio/Installer/vswhere.exe"
  $studio = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
  if (-not $studio) { throw 'no Visual C++ found' }
  $build = Join-Path $work $Name
  $script = Join-Path $work "$Name.cmd"
  if (-not $ShowOnly) {
    New-Item -ItemType Directory -Force $build | Out-Null
    Set-Content -LiteralPath $script -Encoding ascii -Value @(
      '@echo off'
      "call `"$studio\VC\Auxiliary\Build\vcvars64.bat`" >nul || exit /b 1"
      "cd /d `"$build`" || exit /b 1"
      "cl /nologo /std:c++20 /EHsc /W4 /WX /O2 /I`"$rules`" `"$PSScriptRoot\rules-test\$Main`" `"$rules\*.cpp`" /Fe:$Name-test.exe || exit /b 1"
      "`"$build\$Name-test.exe`" $Argument"
    )
  }
  $log = Join-Path $results "$Name.txt"
  $code = Invoke-Step $Name "$env:SystemRoot\System32\cmd.exe" @('/d', '/c', $script) $log 5
  if (-not $ShowOnly) { Get-Content -LiteralPath $log | Where-Object { $_ -match '^FAIL|^(rules|building|crowd|machines|first-scene|turret-recovery|show):|error|warning' } | ForEach-Object { Write-Host $_ } }
  if ($code -ne 0) { Stop-Here "the tests failed: $log" }
}

$cacheBefore = [Environment]::GetEnvironmentVariable('UE-LocalDataCachePath')
try {
  # For this process and what it starts, not for the user.
  [Environment]::SetEnvironmentVariable('UE-LocalDataCachePath', (Join-Path $work 'ddc'))

  if (& $wants 'reference') {
    if (-not $ShowOnly) { Remove-Item -LiteralPath $playedFrom -ErrorAction Ignore }
    $commit = [regex]::Match((Get-Content -Raw (Join-Path $PSScriptRoot 'tools/export-rules.mjs')), "GAME_COMMIT = '(\w+)'").Groups[1].Value
    if (-not $ShowOnly) {
      # The rules, the data and the scenes, without the models, which are not in Git.
      if (Test-Path -LiteralPath $game) { Remove-Item -LiteralPath $game -Recurse -Force }
      New-Item -ItemType Directory -Force $game, $reference | Out-Null
      $archive = Join-Path $work 'game.tar'
      git -C $repo archive -o $archive "${commit}:projects/scrap-arena/game" scripts data scenes shaders project.godot
      if ($LASTEXITCODE -ne 0) { throw "no game at $commit" }
      & "$env:SystemRoot/System32/tar.exe" -x -f $archive -C $game
      if ($LASTEXITCODE -ne 0) { throw 'the copy of the game failed' }
      Remove-Item -LiteralPath $archive
      foreach ($file in Get-ChildItem (Join-Path $game 'data/modules/*.tres')) {
        $kept = Get-Content -LiteralPath $file.FullName | Where-Object { $_ -notmatch '^(\[ext_resource type="PackedScene"|model = )' }
        Set-Content -LiteralPath $file.FullName -Value $kept -Encoding utf8NoBOM
      }
      Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'tools/reference.gd') -Destination $game
    }
    # The import complains of the missing models; what counts is the next step.
    $null = Invoke-Step 'godot-import' $Godot @('--headless', '--path', $game, '--import') (Join-Path $results 'godot-import.txt') 5
    $code = Invoke-Step 'reference' $Godot @('--headless', '--fixed-fps', '60', '--path', $game, '-s', 'res://reference.gd', '--', $scenarioFile, $reference) (Join-Path $results 'reference.txt') 5
    if ($code -ne 0) { Stop-Here "Godot gave no reference: $(Join-Path $results 'reference.txt')" }
    if (-not $ShowOnly) { Set-Content -LiteralPath $playedFrom -Value (Get-Print $inputs) }
  }

  if (& $wants 'rules') {
    Assert-Current $playedFrom $inputs 'reference'
    Test-Rules 'rules' 'main.cpp' "`"$($reference -replace '\\', '/')`""
  }

  if (& $wants 'building-rules') {
    Test-Rules 'building-rules' 'building.cpp' ''
    Test-Rules 'crowd-rules' 'crowd-scene.cpp' ''
  }

  if (& $wants 'machines-rules') { Test-Rules 'machines-rules' 'two-machines.cpp' '' }

  if (& $wants 'first-scene-rules') {
    Test-Rules 'first-scene-rules' 'first-scene.cpp' ''
    Test-Rules 'turret-recovery-rules' 'turret-recovery.cpp' ''
    Test-Rules 'show-rules' 'scene-show.cpp' ''
  }

  if (& $wants 'build') {
    # Without it the first run would make every shader again.
    $ddc = Join-Path $work 'ddc'
    if (-not (Test-Path -LiteralPath $ddc) -and (Test-Path -LiteralPath $oldCache)) {
      if ($ShowOnly) { Write-Host "[cache] copy $oldCache to $ddc" } else { Copy-Item -LiteralPath $oldCache -Destination $ddc -Recurse }
    }
    if (-not $ShowOnly) {
      Remove-Item -LiteralPath $builtFrom -ErrorAction Ignore
      $print = Get-Print $sources
      Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'project/ScrapTrial.uproject') -Destination $uproject
      foreach ($part in 'Config', 'Source') {
        robocopy (Join-Path $PSScriptRoot "project/$part") (Join-Path $project $part) /MIR /NJH /NJS /NDL /NFL | Out-Null
        if ($LASTEXITCODE -ge 8) { throw "copying $part failed" }
      }
    }
    $log = Join-Path $results 'build.txt'
    $code = Invoke-Step 'build' (Join-Path $Engine 'Engine/Build/BatchFiles/Build.bat') @('ScrapTrialEditor', 'Win64', 'Development', "-Project=$uproject", '-WaitMutex', '-NoHotReload') $log 30
    if ($code -ne 0) {
      if (Test-Path -LiteralPath $log) { Get-Content -LiteralPath $log | Where-Object { $_ -match 'error' } | Select-Object -First 20 | ForEach-Object { Write-Host $_ } }
      Stop-Here "the build failed: $log"
    }
    if (-not $ShowOnly) { Set-Content -LiteralPath $builtFrom -Value $print }
  }

  if ($Stage -eq 'package') {
    $drawn = @(Get-Shapes)
    if (-not $ShowOnly) { Remove-Item -LiteralPath $packagedFrom -ErrorAction Ignore }
    $log = Join-Path $results 'material.txt'
    $code = Invoke-Step 'material' $editor @($uproject, '-run=pythonscript', "-script=$((Join-Path $PSScriptRoot 'tools/cube-material.py') -replace '\\', '/')", '-unattended', '-nosound', '-stdout', '-FullStdOutLogOutput') $log 10
    if (-not $ShowOnly -and ($code -ne 0 -or -not (Select-String -LiteralPath $log -SimpleMatch 'cube-material: saved' -Quiet))) { Stop-Here "the cubes' material was not made: $log" }
    $log = Join-Path $results 'package.txt'
    $code = Invoke-Step 'package' (Join-Path $Engine 'Engine/Build/BatchFiles/RunUAT.bat') @('BuildCookRun', "-project=$uproject", '-platform=Win64', '-clientconfig=Development',
      '-build', '-cook', '-stage', '-pak', '-archive', "-archivedirectory=$archive", '-nocompileeditor', '-noP4', '-unattended', '-utf8output') $log 20
    if (-not $ShowOnly) {
      if ($code -ne 0 -or -not (Test-Path -LiteralPath $packagedGame)) { Stop-Here "the game was not packaged: $log" }
      Set-Content -LiteralPath $packagedFrom -Value (Get-Print $sources)
      Write-Host "packaged: $packagedGame"
      if ($Shapes) {
        # Opened by itself the game shows the trial's yard: what makes it the first scene is on its command line.
        $open = Join-Path $archive 'Windows/play-first-scene.cmd'
        $options = (@('-windowed', '-ResX=1600', '-ResY=900') + @(Get-FirstScene) + $drawn | ForEach-Object { $_ -match '\s' ? ('"{0}"' -f $_) : $_ }) -join ' '
        Set-Content -LiteralPath $open -Encoding ascii -Value ('@start "" "%~dp0ScrapTrial\Binaries\Win64\ScrapTrial.exe" {0}' -f $options)
        Write-Host "to play: $open"
      }
    }
  }

  if ($Stage -eq 'quiet') { Assert-Quiet }
  if ($Packaged) { Assert-Current $packagedFrom $sources 'package' }
  elseif ($Stage -in 'seen', 'play', 'building', 'falls', 'nudge', 'model', 'machines', 'first-scene', 'crowd', 'change' -or (& $wants 'try')) { Assert-Current $builtFrom $sources 'build' }
  if (& $wants 'try') {
    Assert-Current $playedFrom $inputs 'reference'
    $rows = @()
    $ways = $Drive -eq 'both' ? @('formula', 'forces') : @($Drive)
    foreach ($way in $ways) { foreach ($name in $scenarios) {
      $folder = Join-Path $results "$way/$name"
      if (-not $ShowOnly) { New-Item -ItemType Directory -Force $folder | Out-Null }
      $code = Invoke-Step "$way-$name" $editor ($start + @('-nullrhi', '-nosound', '-unattended', "-TrialDrive=$way", "-TrialScenario=$name", "-TrialOut=$folder", "-abslog=$(Join-Path $folder 'game.log')")) (Join-Path $folder 'output.txt') 5
      if ($ShowOnly) { continue }
      $text = ($name -eq 'round' ? (node (Join-Path $PSScriptRoot 'tools/check-round.mjs') $folder $way) : (node (Join-Path $PSScriptRoot 'tools/check.mjs') $folder (Join-Path $reference $name) $name $way)) | Out-String
      Set-Content -LiteralPath (Join-Path $folder 'check.json') -Value $text -Encoding utf8
      $check = $text | ConvertFrom-Json
      # Passed only when the checker says so: a checker that stops says nothing.
      $why = @($check.failures | Where-Object { $_ })
      if ($check.passed -ne $true -and -not $why) { $why = @('the checker gave no answer') }
      if ($code -ne 0) { $why = @("exit code $code") + $why }
      $rows += '| {0} | {1} | {2} | {3} |' -f "$way $name", ($why ? 'FAILED' : 'passed'), (($why -join '; ') -replace '\|', '/'), ($check.figures | ConvertTo-Json -Compress -Depth 5)
      Write-Host "[$way $name] $($why ? "FAILED: $($why -join '; ')" : 'passed')"
    } }
    Write-Summary $rows
    if (-not $ShowOnly -and @($rows -cmatch '\| FAILED \|')) { throw 'not every scenario passed' }
  } elseif ($Stage -in 'building', 'falls') {
    $rows = @()
    $unseen = @('-nullrhi')
    $seen = @('-windowed', '-ResX=1600', '-ResY=900')
    # Without waiting for the screen: the game's clock is fixed, so this only saves time.
    $checks = @(
      @{ name = 'control'; runs = @('control'); file = $window; scenario = 'ground-gone'; more = $seen + '-novsync'; pictures = $true }
      @{ name = 'falls'; runs = @('fall-1', 'fall-2', 'fall-3'); file = $editor; scenario = 'demolition'; more = $unseen }
      @{ name = 'pictures'; runs = @('pictures'); file = $window; scenario = 'demolition'; more = $seen + '-novsync'; pictures = $true }
      @{ name = 'timed'; runs = @('timed'); file = $window; scenario = 'demolition'; more = $seen + '-novsync' }
    ) | Where-Object { $_.name -in $scenarios -and ($_.name -ne 'timed' -or $_.name -in $Only) }
    foreach ($check in $checks) {
      if ($check.name -eq 'timed') {
        $answer = Measure-Runs 'timed' $check.file ($check.more + "-TrialScenario=$($check.scenario)")
        if ($answer.row) { $rows += $answer.row }
        continue
      }
      $why = @()
      $folders = @(
        foreach ($run in $check.runs) {
          $folder = Join-Path $results $run
          if (-not $ShowOnly) { New-Item -ItemType Directory -Force $folder | Out-Null }
          $more = $check.more + ($check.pictures ? @("-TrialShot=$(Join-Path $folder 'seen.png')") : @())
          $code = Invoke-Step $run $check.file ($start + $more + @('-nosound', '-unattended', "-TrialScenario=$($check.scenario)", "-TrialOut=$folder", "-abslog=$(Join-Path $folder 'game.log')")) (Join-Path $folder 'output.txt') 12
          if (-not $ShowOnly -and $code -ne 0) { $why += "$run ended with $code" }
          $folder
        }
      )
      if ($ShowOnly) { Write-Host "[check] node tools/check-demolition.mjs $folders"; continue }
      $text = node (Join-Path $PSScriptRoot 'tools/check-demolition.mjs') @folders | Out-String
      Set-Content -LiteralPath (Join-Path $results "check-$($check.name).json") -Value $text -Encoding utf8
      $answer = $text | ConvertFrom-Json
      $why += @($answer.failures | Where-Object { $_ })
      if ($answer.passed -ne $true -and -not $why) { $why = @('the checker gave no answer') }
      $rows += '| {0} | {1} | {2} | {3} |' -f $check.name, ($why ? 'FAILED' : 'passed'), (($why -join '; ') -replace '\|', '/'), ($answer.figures | ConvertTo-Json -Compress -Depth 6)
      Write-Host "[$($check.name)] $($why ? "FAILED: $($why -join '; ')" : 'passed')"
      if ($why) { break }
    }
    Write-Summary $rows
    if (-not $ShowOnly -and @($rows -cmatch '\| FAILED \|')) { throw 'the building did not pass' }
  } elseif ($Stage -eq 'nudge') {
    # In mm/s, over 0 to the east. Mixed, so that the order does not tell. check-nudge.mjs knows the same.
    $number = 0
    $folders = @(
      foreach ($nudge in '0', '0.01', '-0.1', '1', '-0.01', '0.1', '-1', '0') {
        $run = "nudge-$((++$number))"
        $folder = Join-Path $results $run
        if (-not $ShowOnly) { New-Item -ItemType Directory -Force $folder | Out-Null }
        $null = Invoke-Step $run $editor ($start + @('-nullrhi', '-nosound', '-unattended', '-TrialScenario=demolition', "-TrialNudge=$nudge", "-TrialOut=$folder", "-abslog=$(Join-Path $folder 'game.log')")) (Join-Path $folder 'output.txt') 2
        $folder
      }
    )
    if ($ShowOnly) { Write-Host "[check] node tools/check-nudge.mjs $folders" }
    else {
      $text = node (Join-Path $PSScriptRoot 'tools/check-nudge.mjs') @folders | Out-String
      Set-Content -LiteralPath (Join-Path $results 'check-nudge.json') -Value $text -Encoding utf8
      $answer = $text | ConvertFrom-Json
      $said = $answer.outcome ? $answer.outcome : 'not concluded: the checker gave no answer'
      if ($answer.smallest_mm_s) { $said += ", from $($answer.smallest_mm_s) mm/s$($answer.only_largest ? ', the largest push only' : '')" }
      Write-Host "[nudge] $said $(@($answer.failures) -join '; ')"
      Write-Summary @('| {0} | {1} | {2} | {3} |' -f 'nudge', $said, ((@($answer.failures) -join '; ') -replace '\|', '/'), ($answer.figures | ConvertTo-Json -Compress -Depth 5))
    }
  } elseif ($Stage -eq 'model') {
    $part = $Only ? $Only[0] : 'heavy_cannon'
    $path = "projects/scrap-arena/game/data/models/$($part -eq 'wheel' ? 'vehicle' : 'tank')/$part.glb"
    $glb = "$(Get-Models)/$($path -replace '^.*/models/')"
    $checker = Join-Path $PSScriptRoot 'tools/check-model.mjs'
    $imported = Join-Path $results 'imported.json'
    # Says what the checker says, and stops at the first thing that is not right.
    $check = {
      param([string]$What, [string[]]$With)
      if ($ShowOnly) { Write-Host "[check] node tools/check-model.mjs $What $With"; return }
      $said = @(node $checker $What @With)
      $ended = $LASTEXITCODE
      Add-Content -LiteralPath (Join-Path $results 'check-model.txt') -Value (@("$($What):") + $said) -Encoding utf8
      $said | ForEach-Object { Write-Host "[$part $What] $_" }
      if ($ended -ne 0) { Stop-Here "$part, $($What): not right" }
      if ($What -eq 'imported') { return [regex]::Match($said -join "`n", '(?m)^turn: (\d+)$').Groups[1].Value }
    }
    $null = & $check 'source' @($glb, (Join-Path $repo 'assets.manifest'), $path)
    Import-Parts @(@{ part = $part; source = $glb; out = $imported })
    $turn = & $check 'imported' @($glb, $imported)
    if ($ShowOnly) { $turn = '<turn>' }
    if ($part -eq 'heavy_cannon') {
      foreach ($run in 'models', 'boxes') {
        $folder = Join-Path $results $run
        if (-not $ShowOnly) { New-Item -ItemType Directory -Force $folder | Out-Null }
        $shapes = @($run -eq 'models' ? "-TrialModels=$turn" : $null | Where-Object { $_ })
        $code = Invoke-Step $run $window ($start + $shapes + @('-windowed', '-ResX=1600', '-ResY=900', '-novsync', '-nosound', '-unattended', '-TrialScenario=model', "-TrialOut=$folder",
          "-TrialShot=$(Join-Path $folder 'seen.png')", "-abslog=$(Join-Path $folder 'game.log')")) (Join-Path $folder 'output.txt') 5
        if ($code -ne 0) { Stop-Here "$run ended with $code" }
      }
      $null = & $check 'shown' @($glb, $imported, $results)
      if (-not $ShowOnly) { Write-Host "pictures: $results, in models and boxes" }
    }
    Write-Summary
  } elseif ($Stage -eq 'machines') {
    $folder = Get-Models
    $checker = Join-Path $PSScriptRoot 'tools/check-machines.mjs'
    $imported = Join-Path $results 'imported'
    if (-not $ShowOnly) { New-Item -ItemType Directory -Force $imported | Out-Null }
    $check = {
      param([string]$What, [string[]]$With)
      if ($ShowOnly) { Write-Host "[check] node tools/check-machines.mjs $What $folder $With"; return '<turn>' }
      $said = @(node $checker $What $folder @With)
      $ended = $LASTEXITCODE
      Add-Content -LiteralPath (Join-Path $results 'check-import.txt') -Value (@("$($What):") + $said) -Encoding utf8
      $said | ForEach-Object { Write-Host "[$What] $_" }
      # What did not come in right is criterion 1's to say: without a turn nothing is played.
      if ($ended -ne 0 -and $What -eq 'source') { Stop-Here 'the source files are not the ones of assets.manifest' }
      return [regex]::Match($said -join "`n", '(?m)^turn: (\d+)$').Groups[1].Value
    }
    $null = & $check 'source' @((Join-Path $repo 'assets.manifest'))
    $parts = @(node --input-type=module -e "import { PARTS } from '$(([uri]$checker).AbsoluteUri)'; console.log(Object.entries(PARTS).flatMap(([folder, parts]) => parts.map((part) => folder + '/' + part)).join('\n'))")
    if (-not $parts) { Stop-Here 'no list of parts' }
    Import-Parts @($parts | ForEach-Object { @{ part = ($_ -split '/')[1]; source = "$folder/$_.glb"; out = ((Join-Path $imported "$(($_ -split '/')[1]).json") -replace '\\', '/') } })
    $turn = & $check 'imported' @($imported)
    $why = @($turn ? $null : 'nothing was played: the import is not right' | Where-Object { $_ })
    foreach ($run in $turn ? @('boxes-1', 'models', 'boxes-2') : @()) {
      if (-not $ShowOnly -and (Get-Date) -gt $lastStart) { $why += "$run was not started: 25 minutes had passed"; break }
      $out = Join-Path $results $run
      if (-not $ShowOnly) { New-Item -ItemType Directory -Force $out | Out-Null }
      $shapes = @($run -eq 'models' ? "-TrialModels=$turn" : $null | Where-Object { $_ })
      $code = Invoke-Step $run $window ($start + $shapes + @('-windowed', '-ResX=1600', '-ResY=900', '-novsync', '-nosound', '-unattended', '-TrialDrive=formula', '-TrialScenario=machines', "-TrialOut=$out",
        "-TrialShot=$(Join-Path $out 'seen.png')", "-abslog=$(Join-Path $out 'game.log')")) (Join-Path $out 'output.txt') 6
      # What was noted until then is still judged.
      if ($code -ne 0) { $why += "$run ended with $code"; break }
    }
    if ($ShowOnly) { $null = & $check 'shown' @($imported, $results); return }
    $text = node $checker 'shown' $folder $imported $results | Out-String
    Set-Content -LiteralPath (Join-Path $results 'check-machines.json') -Value $text -Encoding utf8
    $answer = $text | ConvertFrom-Json
    if (-not $answer.criteria) { $why += 'the checker gave no answer' }
    $number = 0
    $rows = @(foreach ($one in $answer.criteria) {
      $number++
      Write-Host "[criterion $number] $($one.outcome) $(@($one.why | Select-Object -First 5) -join '; ')"
      '| criterion {0} | {1} | {2} | |' -f $number, $one.outcome, ((@($one.why | Select-Object -First 20) -join '; ') -replace '\|', '/')
    })
    $rows += '| frames | noted | | {0} |' -f ($answer.frames | ConvertTo-Json -Compress -Depth 5)
    foreach ($one in @($answer.remarks) + $why | Where-Object { $_ }) { Write-Host "[remark] $one"; $rows += "| remark | | $($one -replace '\|', '/') | |" }
    Write-Summary $rows
    Write-Host "pictures: $results, in boxes-1, models and boxes-2"
    if ($why -or $answer.passed -ne $true) { throw 'not all four criteria hold' }
  } elseif ($Stage -eq 'crowd') {
    $rows = @()
    $scene = { param($count) @('-windowed', '-ResX=1600', '-ResY=900', '-novsync', '-TrialScenario=crowd', "-TrialCrowd=$count") }
    if ($Only) {
      foreach ($count in $Only) { $rows += (Measure-Runs "crowd-$count" $window (& $scene $count) -Once).row }
    } else {
      $answer = Measure-Runs 'crowd-16' $window (& $scene 16)
      $rows += $answer.row
      # Fewer are played only to find where it holds.
      if ($ShowOnly -or $answer.holds -eq $false) { $rows += (Measure-Runs 'crowd-8' $window (& $scene 8)).row }
    }
    Write-Summary $rows
    if (-not $ShowOnly -and @($rows -cmatch '\| FAILED \|')) { throw 'not every run passed' }
  } elseif ($Stage -eq 'change') {
    # A number that is drawn on the screen, in the copy: the next build puts the real one back.
    $file = Join-Path $project 'Source/ScrapTrial/ScrapHud.cpp'
    $line = 'float Y = 24.0f;'
    $rows = @()
    if (-not $ShowOnly) {
      Remove-Item -LiteralPath $builtFrom -ErrorAction Ignore
      if (@(Select-String -LiteralPath $file -SimpleMatch $line).Count -ne 1) { Stop-Here "the line to change is not in $file" }
    }
    foreach ($try in 1..3) {
      $folder = Join-Path $results "change-$try"
      if (-not $ShowOnly) {
        New-Item -ItemType Directory -Force $folder | Out-Null
        (Get-Content -Raw -LiteralPath $file) -replace 'float Y = \d+\.0f;', "float Y = $(24 + $try).0f;" | Set-Content -LiteralPath $file -NoNewline -Encoding utf8NoBOM
      }
      $watch = [Diagnostics.Stopwatch]::StartNew()
      $code = Invoke-Step "change-$try-build" (Join-Path $Engine 'Engine/Build/BatchFiles/Build.bat') @('ScrapTrialEditor', 'Win64', 'Development', "-Project=$uproject", '-WaitMutex', '-NoHotReload') (Join-Path $folder 'build.txt') 5
      if ($code -ne 0) { Stop-Here "the build failed: $folder" }
      $built = $watch.Elapsed.TotalSeconds
      $code = Invoke-Step "change-$try-play" $window ($start + @('-windowed', '-ResX=1600', '-ResY=900', '-novsync', '-nosound', '-unattended', '-TrialScenario=crowd', '-TrialCrowd=2', "-TrialOut=$folder", "-abslog=$(Join-Path $folder 'game.log')")) (Join-Path $folder 'output.txt') 5
      if ($ShowOnly) { continue }
      $ready = $code -eq 0 ? (Get-Content -Raw (Join-Path $folder 'crowd.json') | ConvertFrom-Json).start_up_s : $null
      $rows += '| {0} | {1} | {2} | {3} |' -f "change-$try", ($ready ? 'measured' : 'FAILED'), ($ready ? '' : "it ended with $code"), ('built in {0:n1} s, ready in {1:n1} s, together {2:n1} s' -f $built, $ready, ($built + $ready))
    }
    Write-Summary $rows
  } elseif ($Stage -eq 'seen') {
    $name = $Only ? $Only[0] : 'lost-moving'
    $way = $Drive -eq 'formula' ? 'formula' : 'forces'
    $folder = Join-Path $results $name
    if (-not $ShowOnly) { New-Item -ItemType Directory -Force $folder | Out-Null }
    $code = Invoke-Step "seen-$name" $window ($start + @('-windowed', '-ResX=1600', '-ResY=900', '-nosound', '-unattended', "-TrialDrive=$way", "-TrialScenario=$name", "-TrialOut=$folder",
      "-TrialShot=$(Join-Path $folder 'seen.png')", "-abslog=$(Join-Path $folder 'game.log')")) (Join-Path $folder 'output.txt') 15
    Write-Summary
    if ($code -ne 0) { throw "it ended with $code" }
  } elseif ($Stage -eq 'first-scene') {
    # In a window, for its pictures; a person then plays the same with -Stage play -First.
    $way = $Drive -eq 'formula' ? 'formula' : 'forces'
    if ($Timed) {
      $answer = Measure-Runs 'first-scene' $window (@('-fullscreen', '-ResX=1920', '-ResY=1080', '-novsync', "-TrialDrive=$way", '-TrialScenario=first-scene') + @(Get-Shapes))
      Write-Summary @($answer.row)
      if (-not $ShowOnly -and $answer.row -cmatch '\| FAILED \|') { throw 'the first scene did not pass its measure' }
      return
    }
    $folder = Join-Path $results 'first-scene'
    if (-not $ShowOnly) { New-Item -ItemType Directory -Force $folder | Out-Null }
    $code = Invoke-Step 'first-scene' $window ($start + @('-windowed', '-ResX=1600', '-ResY=900', '-novsync', '-nosound', '-unattended', "-TrialDrive=$way", '-TrialScenario=first-scene', "-TrialOut=$folder",
      "-TrialShot=$(Join-Path $folder 'seen.png')", "-abslog=$(Join-Path $folder 'game.log')") + @(Get-Shapes)) (Join-Path $folder 'output.txt') 8
    if ($ShowOnly) { Write-Host "[check] node tools/check-first-scene.mjs $folder $way"; return }
    $text = node (Join-Path $PSScriptRoot 'tools/check-first-scene.mjs') $folder $way | Out-String
    Set-Content -LiteralPath (Join-Path $folder 'check.json') -Value $text -Encoding utf8
    $answer = $text | ConvertFrom-Json
    $why = @(($code -ne 0 ? "it ended with $code" : $null), ($answer.passed -ne $true -and -not $answer.failures ? 'the checker gave no answer' : $null)) + @($answer.failures) | Where-Object { $_ }
    Write-Host "[first-scene] $($why ? "FAILED: $($why -join '; ')" : 'passed')"
    Write-Summary @('| {0} | {1} | {2} | {3} |' -f 'first-scene', ($why ? 'FAILED' : 'passed'), (($why -join '; ') -replace '\|', '/'), ($answer.figures | ConvertTo-Json -Compress -Depth 6))
    Write-Host "pictures: $folder"
    if ($why) { throw 'the first scene did not pass' }
  } elseif ($Stage -eq 'play') {
    $gun = @($Cannon ? '-TrialCannon' : @()) + @($First ? @(Get-FirstScene) + @(Get-Shapes) : @())
    $code = Invoke-Step 'play' $window ($start + @('-windowed', '-ResX=1600', '-ResY=900', "-TrialDrive=$($Drive -eq 'formula' ? 'formula' : 'forces')", "-abslog=$(Join-Path $results 'game.log')") + $gun) (Join-Path $results 'output.txt') $CapMinutes
    Write-Summary
    if ($code -ne 0) { throw "it ended with $code" }
  } else { Write-Summary }
} finally {
  [Environment]::SetEnvironmentVariable('UE-LocalDataCachePath', $cacheBefore)
}
