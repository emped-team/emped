param(
    [string]$FilterBody = "all",
    [string]$FilterWeapon = "all",
    [string]$OutDir = "",
    [double]$MaxPhantomM = 0.30,
    [double]$MaxDtMs = 150,
    [string]$GodotExe = "",
    [switch]$SkipStage2
)

$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path

function Resolve-GodotBinary {
    param([string]$Requested)
    if ($Requested -ne "") {
        if (Test-Path $Requested) { return (Resolve-Path $Requested).Path }
        throw "Requested -GodotExe not found: $Requested"
    }
    $candidates = @()
    if ($env:GODOT_BIN -and $env:GODOT_BIN.Trim() -ne "") {
        $candidates += $env:GODOT_BIN.Trim()
    }
    $candidates += @(
        (Join-Path $env:LOCALAPPDATA "Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"),
        (Join-Path $env:LOCALAPPDATA "Programs\Godot\Godot_v4.7.2-stable_win64.exe"),
        "C:\Users\wjdgu\Downloads\Godot_v4.7.2-stable_win64_console.exe",
        "C:\Users\wjdgu\Downloads\Godot_v4.7.2-stable_win64.exe"
    )
    foreach ($c in $candidates) {
        if ($c -and (Test-Path $c)) {
            return (Resolve-Path $c).Path
        }
    }
    foreach ($cmdName in @("Godot_v4.7.2-stable_win64_console.exe", "Godot_v4.7.2-stable_win64.exe", "godot4", "godot")) {
        $cmd = Get-Command $cmdName -ErrorAction SilentlyContinue
        if ($cmd) { return $cmd.Source }
    }
    throw "Godot 4.7.2 binary not found. Pass -GodotExe or set GODOT_BIN."
}

$GodotBin = Resolve-GodotBinary -Requested $GodotExe
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

if ($OutDir -eq "") {
    $stamp = Get-Date -Format "yyyy-MM-dd_HHmmss"
    $OutDir = "C:\dev\emped_videos\combat_xray\$stamp"
}
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$OutDir = (Resolve-Path $OutDir).Path

$OverridePath = Join-Path $RepoRoot "override.cfg"
$BackupOverride = $null
if (Test-Path $OverridePath) {
    $BackupOverride = [System.IO.File]::ReadAllText($OverridePath)
}

$IsoDirName = "HeroCraft_xray_iso_$PID"
$IsoFullPath = Join-Path $env:APPDATA $IsoDirName
$OverallExit = 0

function Invoke-GodotStage {
    param(
        [string]$StageName,
        [string[]]$ArgList,
        [string]$LogPath,
        [int]$TimeoutSec = 300
    )
    $outTmp = "$LogPath.stdout"
    $errTmp = "$LogPath.stderr"
    [Console]::WriteLine("=== $StageName START ===")
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $proc = Start-Process -FilePath $GodotBin -ArgumentList $ArgList -WorkingDirectory $RepoRoot -RedirectStandardOutput $outTmp -RedirectStandardError $errTmp -PassThru
    $finished = $proc.WaitForExit($TimeoutSec * 1000)
    $sw.Stop()

    $exitCode = -1
    if ($finished) {
        $proc.WaitForExit()
        $exitCode = if ($null -ne $proc.ExitCode) { [int]$proc.ExitCode } else { 0 }
    } else {
        [Console]::WriteLine("${StageName}_TIMEOUT after ${TimeoutSec}s")
        try { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue } catch {}
        $exitCode = 124
    }

    $outLines = if (Test-Path $outTmp) { @(Get-Content -Path $outTmp -Encoding UTF8 -ErrorAction SilentlyContinue) } else { @() }
    $errLines = if (Test-Path $errTmp) { @(Get-Content -Path $errTmp -Encoding UTF8 -ErrorAction SilentlyContinue) } else { @() }
    $allLines = @($outLines) + @($errLines)
    [System.IO.File]::WriteAllText($LogPath, ($allLines -join "`r`n"), $Utf8NoBom)
    Remove-Item -Force $outTmp, $errTmp -ErrorAction SilentlyContinue

    $fatals = @($allLines | Where-Object { $_ -match 'XRAY_FATAL_|SCRIPT ERROR:|Parse Error:' })
    $highlights = @($allLines | Where-Object { $_ -match '^(XRAY_AUDIT|XRAY_OVERLAY|XRAY_FATAL_)' })
    foreach ($h in $highlights) { [Console]::WriteLine($h) }
    if ($fatals.Count -gt 0) {
        [Console]::WriteLine("--- $StageName ERRORS ---")
        $fatals | Select-Object -First 20 | ForEach-Object { [Console]::WriteLine($_) }
    }
    [Console]::WriteLine(("=== {0} END exit={1} sec={2:N1} errors={3} ===" -f $StageName, $exitCode, $sw.Elapsed.TotalSeconds, $fatals.Count))
    if ($exitCode -ne 0) {
        return $exitCode
    }
    if ($fatals.Count -gt 0) {
        return 1
    }
    return 0
}

try {
    # 1) Create isolated user:// directory + tutorial completion flag
    if (Test-Path $IsoFullPath) {
        Remove-Item -Recurse -Force $IsoFullPath -ErrorAction SilentlyContinue
    }
    New-Item -ItemType Directory -Force -Path $IsoFullPath | Out-Null

    $flagDest = Join-Path $IsoFullPath "emped_tutorial_done.flag"
    $flagSources = @(
        (Join-Path $env:APPDATA "Godot\app_userdata\HeroCraft — BioForge Arena\emped_tutorial_done.flag"),
        (Join-Path $env:APPDATA "Godot\app_userdata\EMPED\emped_tutorial_done.flag")
    )
    $copiedFlag = $false
    foreach ($src in $flagSources) {
        if (Test-Path $src) {
            Copy-Item -Force $src $flagDest
            $copiedFlag = $true
            break
        }
    }
    if (-not $copiedFlag) {
        [System.IO.File]::WriteAllText($flagDest, "1`n", $Utf8NoBom)
    }

    # 2) Write BOM-free UTF-8 override.cfg so Godot uses isolated user:// directory
    $overrideContent = "[application]`nconfig/use_custom_user_dir=true`nconfig/custom_user_dir_name=`"$IsoDirName`"`n"
    [System.IO.File]::WriteAllText($OverridePath, $overrideContent, $Utf8NoBom)

    # 3) Stage 1: Headless audit -> all_moves.tsv & ranked.tsv
    $stage1Args = @(
        "--headless",
        "--path", $RepoRoot,
        "--script", "tools/combat_xray/audit.gd",
        "--",
        "--body", $FilterBody,
        "--weapon", $FilterWeapon,
        "--out-dir", $OutDir
    )
    $stage1Exit = Invoke-GodotStage -StageName "STAGE1_AUDIT" -ArgList $stage1Args -LogPath (Join-Path $OutDir "stage1_audit.log") -TimeoutSec 300
    if ($stage1Exit -ne 0) {
        $OverallExit = $stage1Exit
        throw "Stage 1 audit failed (exit=$stage1Exit)"
    }

    $allMovesPath = Join-Path $OutDir "all_moves.tsv"
    $rankedPath = Join-Path $OutDir "ranked.tsv"
    if (-not (Test-Path $allMovesPath) -or -not (Test-Path $rankedPath)) {
        $OverallExit = 1
        throw "Stage 1 missing expected TSV outputs in $OutDir"
    }

    # 4) Filter Stage 1 rows where phantom_m > MaxPhantomM OR |dt_ms| > MaxDtMs -> exceeding_moves.tsv
    $exceedingPath = Join-Path $OutDir "exceeding_moves.tsv"
    $rankedLines = @(Get-Content -Path $rankedPath -Encoding UTF8)
    $exceedingLines = New-Object System.Collections.Generic.List[string]
    $exceedingLines.Add("body`tweapon`tmove`tscen`tcast`toverlay_d`tphantom_m`tdt_ms`treason")

    $totalRanked = 0
    $exceedCount = 0
    for ($i = 1; $i -lt $rankedLines.Count; $i++) {
        $line = $rankedLines[$i].Trim()
        if ($line -eq "") { continue }
        $cols = $line -split "`t"
        if ($cols.Count -lt 17) { continue }
        $totalRanked++

        $rBody = $cols[1]
        $rWep = $cols[2]
        $rScen = $cols[3]
        $rCast = $cols[4]
        $rMove = $cols[5]
        $rKind = $cols[7]
        if ($rKind -eq "skip") { continue }

        $phantomVal = 0.0
        $dtVal = 0.0
        $hasPhantom = [double]::TryParse($cols[11], [System.Globalization.NumberStyles]::Float, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$phantomVal)
        $hasDt = [double]::TryParse($cols[15], [System.Globalization.NumberStyles]::Float, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$dtVal)
        $ovD = $cols[16]

        $reasons = @()
        if ($hasPhantom -and ($phantomVal -gt $MaxPhantomM)) {
            $reasons += ("phantom>{0:F2}m" -f $MaxPhantomM)
        }
        if ($hasDt -and ([math]::Abs($dtVal) -gt $MaxDtMs)) {
            $reasons += ("|dt|>{0:F0}ms" -f $MaxDtMs)
        }
        if ($reasons.Count -gt 0) {
            $exceedCount++
            $reasonStr = ($reasons -join "+")
            $exceedingLines.Add("$rBody`t$rWep`t$rMove`t$rScen`t$rCast`t$ovD`t$($cols[11])`t$($cols[15])`t$reasonStr")
        }
    }
    [System.IO.File]::WriteAllText($exceedingPath, (($exceedingLines.ToArray()) -join "`n") + "`n", $Utf8NoBom)
    Write-Output ("XRAY_FILTER total={0} exceeding={1} thresholds=(phantom>{2:F2}m OR |dt|>{3:F0}ms) file={4}" -f $totalRanked, $exceedCount, $MaxPhantomM, $MaxDtMs, $exceedingPath)

    # 5) Stage 2: Vulkan Forward+ 2-cut X-Ray PNGs ONLY for threshold-exceeding moves
    $overlayDir = Join-Path $OutDir "overlays"
    $pngCount = 0
    if ($SkipStage2) {
        Write-Output "STAGE2_OVERLAY SKIPPED (-SkipStage2)"
    } elseif ($exceedCount -eq 0) {
        Write-Output "STAGE2_OVERLAY SKIPPED (0 exceeding moves — ALL PASS)"
    } else {
        $stage2Args = @(
            "--path", $RepoRoot,
            "--script", "tools/combat_xray/overlay.gd",
            "--",
            "--moves-tsv", $exceedingPath,
            "--out-dir", $overlayDir
        )
        $stage2Exit = Invoke-GodotStage -StageName "STAGE2_OVERLAY" -ArgList $stage2Args -LogPath (Join-Path $OutDir "stage2_overlay.log") -TimeoutSec 420
        if ($stage2Exit -ne 0) {
            $OverallExit = $stage2Exit
            throw "Stage 2 overlay failed (exit=$stage2Exit)"
        }
        if (Test-Path $overlayDir) {
            $pngCount = @(Get-ChildItem -Path $overlayDir -Filter "*.png" -ErrorAction SilentlyContinue).Count
        }
    }

    Write-Output ("XRAY_PIPELINE_PASS out_dir={0} total={1} exceeding={2} stage2_pngs={3}" -f $OutDir, $totalRanked, $exceedCount, $pngCount)
}
catch {
    Write-Error $_
    if ($OverallExit -eq 0) { $OverallExit = 1 }
}
finally {
    if ($null -ne $BackupOverride) {
        [System.IO.File]::WriteAllText($OverridePath, $BackupOverride, $Utf8NoBom)
    } elseif (Test-Path $OverridePath) {
        Remove-Item -Force $OverridePath -ErrorAction SilentlyContinue
    }
    if (Test-Path $IsoFullPath) {
        Remove-Item -Recurse -Force $IsoFullPath -ErrorAction SilentlyContinue
    }
}

exit $OverallExit
