# Starts the game with the program in this folder, in its window, and waits for it to end. Started by
# series-x.cmd (the game sees an Xbox Series X) and series-s.cmd (which passes -SeriesS); both hand on
# -Intro, which keeps the game's intro video.
#
# The game's folder and the options are read from options.ini in the package's folder (options.ps1;
# configure.cmd writes the folder, the output size and the add-ons into it), at each launch. The
# shader cache, the game's saves and settings, and the log stay there too: cache\, data\,
# logs\play.log (written anew at each launch). Nothing is asked and nothing is downloaded here: DLSS's, Streamline's and FSR's
# libraries are configure.cmd's to fetch, and the game starts without those that are not there.
param([switch]$Intro, [switch]$SeriesS, [switch]$Rtx3060)
$ErrorActionPreference = 'Stop'
$bin = $PSScriptRoot
$here = Split-Path -Parent $bin

. (Join-Path $bin 'options.ps1')
. (Join-Path $bin 'libraries.ps1')
$ini = Join-Path $here 'options.ini'
$opt = Read-Options $ini
$owned = @(Get-OwnedAddons $opt['licenses'] $ini)

if (-not $opt['game_dir']) { throw "no game folder in ${ini}: run configure.cmd first" }
$title = Join-Path $opt['game_dir'] 'game_scarlett_master.exe'
if (-not (Test-Path -LiteralPath $title)) { throw "no game at ${title}: run configure.cmd again" }

# Only these switches: none taken over from the shell this is started in.
Get-ChildItem env:LARP_* | ForEach-Object { Remove-Item "env:$($_.Name)" }
$env:LARP_CACHE_DIR = Join-Path $here 'cache'
$env:LARP_DATA_DIR = Join-Path $here 'data'
$env:LARP_FRAME_RATE = $opt['frame_rate']
# The output size the game renders at; without the variable the game keeps the one its settings hold.
if ($opt['resolution'] -ne 'default') { $env:LARP_RESOLUTION = $opt['resolution'] }
# DLSS's and FSR's libraries, where configure.cmd put them. Streamline's folder is bin\streamline,
# where the program looks for it by itself.
$env:LARP_DLSS_PATH = Join-Path $bin 'dlss'
$env:LARP_FSR_PATH = Join-Path $bin 'fsr'
$absent = @(Get-LibrarySets | Where-Object { @(Get-MissingFiles $bin $_).Count } | ForEach-Object { $_.name })
if ($owned.Count) { $env:LARP_OWNED = ($owned | ForEach-Object { $Addons[$_].id }) -join ',' }
# Mouse and keyboard as a pad, as bindings.ini (beside options.ini) binds them; without the file, the
# fixed keyboard table.
$bindings = Join-Path $here 'bindings.ini'
if (Test-Path $bindings) { $env:LARP_MNK_BINDINGS = $bindings }

# RTX 3060 6GB Laptop + 16 GB RAM + 8C/16T one-click preset (`rtx3060-6gb.cmd`):
# DLSS Performance (0.5) + FSR 2x Frame Generation (when bin\dlss / bin\fsr are present),
# Reflex Boost, 1-level texture mip drop (saves ~75% nearest texture VRAM), and tuned worker caps.
# Use series-s.cmd instead if you want to adjust upscaler / frame gen / texture detail live in F10.
$streamBudget = $opt['stream_budget']
if ($Rtx3060) {
    $hasDlss = Test-Path -LiteralPath (Join-Path $bin 'dlss\nvngx_dlss.dll')
    $hasFsrUp = Test-Path -LiteralPath (Join-Path $bin 'fsr\amd_fidelityfx_upscaler_dx12.dll')
    $hasFsrFg = Test-Path -LiteralPath (Join-Path $bin 'fsr\amd_fidelityfx_framegeneration_dx12.dll')
    if ($hasDlss) {
        $env:LARP_UPSCALER = 'dlss'
        $env:LARP_UPSCALER_SCALE = '0.5'
    } elseif ($hasFsrUp) {
        $env:LARP_UPSCALER = 'fsr'
        $env:LARP_UPSCALER_SCALE = '0.5'
    }
    if ($hasFsrFg -and $env:LARP_UPSCALER) {
        $env:LARP_FRAME_GENERATOR = 'fsr'
        $env:LARP_FRAME_GENERATION = '2x'
    }
    $env:LARP_REFLEX = 'boost'
    $env:LARP_TEXTURE_DETAIL = '1'
    $env:LARP_SUBRENDER_WORKERS = '6'
    $env:LARP_DSTORAGE_WORKERS = '4'
    $env:LARP_PIPELINE_WORKERS = '5'
    if ($streamBudget -eq 'default') { $streamBudget = '2600' }
}

$logs = Join-Path $here 'logs'
New-Item -ItemType Directory -Force $env:LARP_CACHE_DIR, $env:LARP_DATA_DIR, $logs | Out-Null
$log = Join-Path $logs 'play.log'
Set-Location $here
$args_ = @('run', "`"$title`"", '--execute')
if ($SeriesS) { $args_ += @('--console', 'series-s') }
if ($streamBudget -ne 'default') { $args_ += @('--stream-budget', $streamBudget) }
$args_ += '--'
if (-not $Intro) { $args_ += '-skipToIIS' }
Write-Host "game: $title, as an Xbox Series $(if ($SeriesS) { 'S' } else { 'X' })$(if ($Rtx3060) { ' [RTX 3060 6GB preset]' })"
Write-Host "options.ini: $($opt['frame_rate']) frames a second, output size $($opt['resolution']), stream budget $streamBudget, add-ons owned: $(if ($owned.Count) { $owned -join ', ' } else { 'none' })"
if ($Rtx3060) {
    $up = if ($env:LARP_UPSCALER) { "$($env:LARP_UPSCALER) scale $($env:LARP_UPSCALER_SCALE)" } else { 'title default (run configure.cmd to fetch DLSS/FSR)' }
    $fg = if ($env:LARP_FRAME_GENERATION) { "$($env:LARP_FRAME_GENERATOR) $($env:LARP_FRAME_GENERATION)" } else { 'off' }
    Write-Host "rtx3060 preset: upscaler=$up, framegen=$fg, reflex=$($env:LARP_REFLEX), texture_detail=-1 level, workers=6/4/5"
}
if ($absent.Count) { Write-Host "not in bin\: $($absent -join ', ') (the game runs without; configure.cmd downloads them)" }
Write-Host "log:  $log"
$p = Start-Process -FilePath (Join-Path $bin 'larp.exe') -ArgumentList $args_ -NoNewWindow -PassThru `
    -RedirectStandardOutput $log -RedirectStandardError "$log.err"
$null = $p.Handle
$p.WaitForExit()
Get-Content "$log.err" | Add-Content $log
Remove-Item -LiteralPath "$log.err"
Write-Host "exit $($p.ExitCode)"
exit $p.ExitCode
