param(
    [ValidateSet("all", "stress", "leak", "hitch_weapons", "hitch_mypage", "bench3")]
    [string]$Suite = "all",
    [string]$Driver = "",
    [switch]$Headless,
    [int]$TimeoutSec = 180,
    [string]$LogDir = ""
)

$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
$GodotExe = Join-Path $env:LOCALAPPDATA "Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
if (-not (Test-Path $GodotExe)) {
    throw "Godot console binary not found: $GodotExe"
}

$OverridePath = Join-Path $RepoRoot "override.cfg"
$BackupOverride = $null
if (Test-Path $OverridePath) {
    $BackupOverride = [System.IO.File]::ReadAllText($OverridePath)
}

$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$IsoDirName = "HeroCraft_bench_iso_$PID"
$IsoFullPath = Join-Path $env:APPDATA $IsoDirName

$Scripts = @()
switch ($Suite) {
    "all"           { $Scripts = @("stress_weapons.gd", "leak_weapons.gd", "hitch_weapons.gd", "hitch_mypage.gd") }
    "bench3"        { $Scripts = @("leak_weapons.gd", "hitch_weapons.gd", "hitch_mypage.gd") }
    "stress"        { $Scripts = @("stress_weapons.gd") }
    "leak"          { $Scripts = @("leak_weapons.gd") }
    "hitch_weapons" { $Scripts = @("hitch_weapons.gd") }
    "hitch_mypage"  { $Scripts = @("hitch_mypage.gd") }
}

if ($LogDir -ne "") {
    New-Item -ItemType Directory -Force -Path $LogDir | Out-Null
}
$TmpLogDir = if ($LogDir -ne "") { $LogDir } else { Join-Path $env:TEMP ("herocraft_bench_" + $PID) }
New-Item -ItemType Directory -Force -Path $TmpLogDir | Out-Null

$OverallFail = 0

try {
    if (Test-Path $IsoFullPath) {
        Remove-Item -Recurse -Force $IsoFullPath -ErrorAction SilentlyContinue
    }
    New-Item -ItemType Directory -Force -Path $IsoFullPath | Out-Null
    # Seed tutorial_done flag so isolated fresh user:// boots directly to Lobby (not first-launch tutorial).
    [System.IO.File]::WriteAllText((Join-Path $IsoFullPath "emped_tutorial_done.flag"), "1`n", $Utf8NoBom)

    # Write override.cfg WITHOUT UTF-8 BOM so Godot ConfigFile parses [application] cleanly.
    $overrideContent = "[application]`nconfig/use_custom_user_dir=true`nconfig/custom_user_dir_name=`"$IsoDirName`"`n"
    [System.IO.File]::WriteAllText($OverridePath, $overrideContent, $Utf8NoBom)

    foreach ($sc in $Scripts) {
        $scriptPath = "tools/bench/$sc"
        $argsList = @("--path", $RepoRoot)
        if ($Headless) { $argsList += "--headless" }
        if ($Driver -ne "") {
            $argsList += @("--rendering-driver", $Driver)
            if ($Driver -eq "opengl3") {
                $argsList += @("--rendering-method", "gl_compatibility")
            }
        }
        $argsList += @("--script", $scriptPath)

        $outLog = Join-Path $TmpLogDir ($sc -replace '\.gd$', '.out.log')
        $errLog = Join-Path $TmpLogDir ($sc -replace '\.gd$', '.err.log')

        Write-Output "=== BENCH_START $sc (driver=$(if ($Driver) { $Driver } else { 'default' }) headless=$Headless) ==="
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $proc = Start-Process -FilePath $GodotExe -ArgumentList $argsList -RedirectStandardOutput $outLog -RedirectStandardError $errLog -PassThru
        $finished = $proc.WaitForExit($TimeoutSec * 1000)
        $sw.Stop()

        $exitCode = -1
        if ($finished) {
            $proc.WaitForExit()
            $exitCode = if ($null -ne $proc.ExitCode) { [int]$proc.ExitCode } else { 0 }
        } else {
            Write-Output "BENCH_TIMEOUT script=$sc after=${TimeoutSec}s"
            try { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue } catch {}
            Get-Process -Name 'Godot*' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
            $exitCode = 124
        }

        $outLines = if (Test-Path $outLog) { @(Get-Content -Path $outLog -Encoding UTF8 -ErrorAction SilentlyContinue) } else { @() }
        $errLines = if (Test-Path $errLog) { @(Get-Content -Path $errLog -Encoding UTF8 -ErrorAction SilentlyContinue) } else { @() }
        $lines = @($outLines) + @($errLines)

        if ($LogDir -ne "") {
            $mergedLog = Join-Path $LogDir ($sc -replace '\.gd$', '.log')
            [System.IO.File]::WriteAllText($mergedLog, ($lines -join "`r`n"), $Utf8NoBom)
        }

        $scriptErrs = @($lines | Where-Object { $_ -match 'SCRIPT ERROR:|Parse Error:|Invalid call|Invalid get index|Invalid set index|Cannot call method' })
        $rgb8Warns = @($lines | Where-Object { $_ -match 'RGB8.*RGBA8|not supported by the GPU' })
        $keyLines = @($lines | Where-Object { $_ -match '^(Godot Engine|D3D12|Vulkan|OpenGL|MON |HITCH |STRESS_DONE|PERF )' })
        foreach ($kl in $keyLines) { Write-Output $kl }

        Write-Output ("BENCH_SUMMARY script={0} exit={1} sec={2:N1} script_errors={3} rgb8_warns={4}" -f $sc, $exitCode, $sw.Elapsed.TotalSeconds, $scriptErrs.Count, $rgb8Warns.Count)
        if ($scriptErrs.Count -gt 0) {
            Write-Output "--- SCRIPT_ERRORS ($sc) ---"
            $scriptErrs | Select-Object -First 20 | ForEach-Object { Write-Output $_ }
        }
        if ($exitCode -ne 0 -or $scriptErrs.Count -gt 0) {
            $OverallFail = 1
        }
    }
}
finally {
    if ($null -ne $BackupOverride) {
        [System.IO.File]::WriteAllText($OverridePath, $BackupOverride, $Utf8NoBom)
    }
    elseif (Test-Path $OverridePath) {
        Remove-Item -Force $OverridePath -ErrorAction SilentlyContinue
    }
    if (Test-Path $IsoFullPath) {
        Remove-Item -Recurse -Force $IsoFullPath -ErrorAction SilentlyContinue
    }
    if ($LogDir -eq "" -and (Test-Path $TmpLogDir)) {
        Remove-Item -Recurse -Force $TmpLogDir -ErrorAction SilentlyContinue
    }
}

exit $OverallFail
