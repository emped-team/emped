param(
  [string]$GodotPath = "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe",
  [string]$ProjectPath = "C:\dev\emped",
  [int]$MaxParallel = 14,
  [int]$SuiteTimeoutSec = 240,
  [switch]$Loop
)

# BioForge x HeroCraft — Parallel 32-Suite Headless QA Runner (strict suite count, PASS marker + SCRIPT ERROR + per-suite 240s timeout gate, PID-isolated!)
# Never globally kill unrelated running Godot sessions; only kill processes spawned by this runner.

$parallelSuites = @(
  "tests/verify_awakening_skills.gd",
  "tests/verify_combat.gd",
  "tests/verify_combat_command_strictness.gd",
  "tests/verify_combat_fuzzing.gd",
  "tests/verify_guest_motion_and_net_sync.gd",
  "tests/verify_host_guest_visual_motion.gd",
  "tests/verify_3body_real_input_qa.gd",
  "tests/verify_signature_combo_trials.gd",
  "tests/verify_hit_reaction_matrix.gd",
  "tests/verify_combo_extension.gd",
  "tests/verify_jungwon_combo_profile.gd",
  "tests/verify_key_mash_stability.gd",
  "tests/verify_wave10_combat_depth.gd",
  "tests/verify_balance_metrics.gd",
  "tests/verify_projectiles.gd",
  "tests/verify_custom_lab.gd",
  "tests/verify_tutorial_and_ux.gd",
  "tests/verify_motion_library.gd",
  "tests/test_ui_layout.gd",
  "tests/verify_rig_and_basics.gd",
  "tests/compile_shaders.gd",
  "tests/verify_pve.gd",
  "tests/verify_challenge_mode.gd",
  "tests/verify_progression.gd",
  "tests/verify_closed_arena.gd",
  "tests/verify_audio_bgm.gd",
  "tests/verify_emote_gacha.gd",
  "tests/verify_camera_tracking.gd",
  "tests/verify_modular_avatar.gd"
)

if ($Loop) {
  $parallelSuites = @($parallelSuites | Where-Object { $_ -ne "tests/verify_awakening_skills.gd" })
}

function Invoke-GodotSuite {
  param([string]$Godot, [string]$Project, [string]$Suite, [int]$TimeoutSec)
  $sw = [System.Diagnostics.Stopwatch]::StartNew()
  $uid = [Guid]::NewGuid().ToString("N")
  $outFile = Join-Path $env:TEMP "emped_qa_${uid}_out.txt"
  $errFile = Join-Path $env:TEMP "emped_qa_${uid}_err.txt"
  $proc = Start-Process -FilePath $Godot `
    -ArgumentList @("--headless", "--rendering-method", "gl_compatibility", "--path", $Project, "-s", $Suite) `
    -RedirectStandardOutput $outFile `
    -RedirectStandardError $errFile `
    -PassThru -WindowStyle Hidden
  $null = $proc.Handle
  $finished = $proc.WaitForExit($TimeoutSec * 1000)
  $timedOut = -not $finished
  if ($timedOut) {
    try { & taskkill /PID $proc.Id /T /F 2>&1 | Out-Null } catch {}
    try { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue } catch {}
    Start-Sleep -Milliseconds 300
  }
  $proc.Refresh()
  $rawCode = if ($timedOut) { 124 } elseif ($null -ne $proc.ExitCode) { [int]$proc.ExitCode } else { 0 }
  $lines = @()
  if (Test-Path $outFile) { $lines += @(Get-Content $outFile -ErrorAction SilentlyContinue) }
  if (Test-Path $errFile) { $lines += @(Get-Content $errFile -ErrorAction SilentlyContinue) }
  Remove-Item $outFile, $errFile -Force -ErrorAction SilentlyContinue
  $sw.Stop()

  $text = ($lines | Out-String)
  $code = $rawCode
  $hasScriptErr = ($text -match "SCRIPT ERROR:|Parse Error:")
  if ($hasScriptErr -and ($code -eq 0 -or $code -eq 124)) { $code = 2 }
  $hasPassMarker = ($text -match "PASS|PASSED|COMPILED \d+ SHADERS|0 violations|0 failed")
  if (-not $hasPassMarker -and $code -eq 0) { $code = 3 }
  $passLine = ($lines | Where-Object { $_ -match "PASS|PASSED|COMPILED \d+ SHADERS|0 violations|0 failed" } | Select-Object -Last 1)
  $tail = (($lines | Select-Object -Last 3) -join " | ")
  if ($timedOut) {
    $tail = "[TIMEOUT ${TimeoutSec}s] $tail"
  } elseif ($passLine -and ($tail -notmatch "PASS|PASSED|COMPILED|0 violations|0 failed")) {
    $tail = "$passLine | $tail"
  }
  return [PSCustomObject]@{
    Suite   = $Suite
    Exit    = $code
    Sec     = [int]$sw.Elapsed.TotalSeconds
    Tail    = $tail
    FailLog = if ($code -ne 0) { ($lines | Select-Object -Last 40) -join "`n" } else { "" }
  }
}

$totalSw = [System.Diagnostics.Stopwatch]::StartNew()
$results = @()

# Launch parallel worker jobs throttled to MaxParallel (longest suites first for optimal makespan!)
$queue = [System.Collections.Queue]::new()
foreach ($s in $parallelSuites) { $queue.Enqueue($s) }

$running = @()
while ($queue.Count -gt 0 -or $running.Count -gt 0) {
  while ($queue.Count -gt 0 -and $running.Count -lt $MaxParallel) {
    $suite = $queue.Dequeue()
    $job = Start-Job -ScriptBlock {
      param($g, $p, $s, $tsec)
      $sw = [System.Diagnostics.Stopwatch]::StartNew()
      $uid = [Guid]::NewGuid().ToString("N")
      $outFile = Join-Path $env:TEMP "emped_qa_${uid}_out.txt"
      $errFile = Join-Path $env:TEMP "emped_qa_${uid}_err.txt"
      $proc = Start-Process -FilePath $g `
        -ArgumentList @("--headless", "--rendering-method", "gl_compatibility", "--path", $p, "-s", $s) `
        -RedirectStandardOutput $outFile `
        -RedirectStandardError $errFile `
        -PassThru -WindowStyle Hidden
      $null = $proc.Handle
      $finished = $proc.WaitForExit($tsec * 1000)
      $timedOut = -not $finished
      if ($timedOut) {
        try { & taskkill /PID $proc.Id /T /F 2>&1 | Out-Null } catch {}
        try { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue } catch {}
        Start-Sleep -Milliseconds 300
      }
      $proc.Refresh()
      $code = if ($timedOut) { 124 } elseif ($null -ne $proc.ExitCode) { [int]$proc.ExitCode } else { 0 }
      $out = @()
      if (Test-Path $outFile) { $out += @(Get-Content $outFile -ErrorAction SilentlyContinue) }
      if (Test-Path $errFile) { $out += @(Get-Content $errFile -ErrorAction SilentlyContinue) }
      Remove-Item $outFile, $errFile -Force -ErrorAction SilentlyContinue
      $text = ($out | Out-String)
      if (($text -match "SCRIPT ERROR:|Parse Error:") -and ($code -eq 0 -or $code -eq 124)) { $code = 2 }
      if (-not ($text -match "PASS|PASSED|COMPILED \d+ SHADERS|0 violations|0 failed") -and $code -eq 0) { $code = 3 }
      $passLine = ($out | Where-Object { $_ -match "PASS|PASSED|COMPILED \d+ SHADERS|0 violations|0 failed" } | Select-Object -Last 1)
      $tail = (($out | Select-Object -Last 3) -join " | ")
      if ($timedOut) {
        $tail = "[TIMEOUT ${tsec}s] $tail"
      } elseif ($passLine -and ($tail -notmatch "PASS|PASSED|COMPILED|0 violations|0 failed")) {
        $tail = "$passLine | $tail"
      }
      $sw.Stop()
      [PSCustomObject]@{
        Suite   = $s
        Exit    = $code
        Sec     = [int]$sw.Elapsed.TotalSeconds
        Tail    = $tail
        FailLog = if ($code -ne 0) { ($out | Select-Object -Last 40) -join "`n" } else { "" }
      }
    } -ArgumentList $GodotPath, $ProjectPath, $suite, $SuiteTimeoutSec
    $running += $job
  }
  $done = $running | Where-Object { $_.State -ne "Running" }
  if ($done) {
    foreach ($d in $done) {
      $res = Receive-Job $d
      Remove-Job $d -Force
      if ($res) {
        $results += $res
        Write-Host ("[{0}s] EXIT={1} {2} :: {3}" -f $res.Sec, $res.Exit, $res.Suite, $res.Tail)
        if ($res.Exit -ne 0) {
          Write-Output ("=== FAIL OUTPUT: " + $res.Suite + " ===")
          Write-Output $res.FailLog
        }
      }
    }
    $running = @($running | Where-Object { $done -notcontains $_ })
  } else {
    Start-Sleep -Milliseconds 300
  }
}

# Run verify_performance.gd SOLO (clean CPU timing without parallel contention!)
$perfRes = Invoke-GodotSuite -Godot $GodotPath -Project $ProjectPath -Suite "tests/verify_performance.gd" -TimeoutSec $SuiteTimeoutSec
Write-Host ("[{0}s] EXIT={1} tests/verify_performance.gd (solo) :: {2}" -f $perfRes.Sec, $perfRes.Exit, $perfRes.Tail)
$results += $perfRes
if ($perfRes.Exit -ne 0) { Write-Output "=== FAIL OUTPUT: verify_performance ==="; Write-Output $perfRes.FailLog }

# Run verify_multiplayer.gd SOLO with isolated relay server
$env:PORT = "18765"; $env:EMPED_TEST_PORT = "18765"
$srv = Start-Process -FilePath "node" -ArgumentList "relay_server/server.mjs" -WorkingDirectory $ProjectPath -PassThru -WindowStyle Hidden
Start-Sleep -Milliseconds 1500
$mpRes = Invoke-GodotSuite -Godot $GodotPath -Project $ProjectPath -Suite "tests/verify_multiplayer.gd" -TimeoutSec $SuiteTimeoutSec
Stop-Process -Id $srv.Id -Force -ErrorAction SilentlyContinue
Write-Host ("[{0}s] EXIT={1} tests/verify_multiplayer.gd (solo) :: {2}" -f $mpRes.Sec, $mpRes.Exit, $mpRes.Tail)
$results += $mpRes
if ($mpRes.Exit -ne 0) { Write-Output "=== FAIL OUTPUT: verify_multiplayer ==="; Write-Output $mpRes.FailLog }

# Run verify_netcode_latency.gd SOLO (clean RTT/jitter/packet-loss timing without CPU contention!)
$netRes = Invoke-GodotSuite -Godot $GodotPath -Project $ProjectPath -Suite "tests/verify_netcode_latency.gd" -TimeoutSec $SuiteTimeoutSec
Write-Host ("[{0}s] EXIT={1} tests/verify_netcode_latency.gd (solo) :: {2}" -f $netRes.Sec, $netRes.Exit, $netRes.Tail)
$results += $netRes
if ($netRes.Exit -ne 0) { Write-Output "=== FAIL OUTPUT: verify_netcode_latency ==="; Write-Output $netRes.FailLog }

$totalSw.Stop()
$expectedCount = $parallelSuites.Count + 3
$failed = ($results | Where-Object { $_.Exit -ne 0 }).Count
$missing = [Math]::Max(0, $expectedCount - $results.Count)
$modeTag = if ($Loop) { " (LOOP MODE: awakening excluded)" } else { "" }
Write-Output ("=== PARALLEL QA SUMMARY ({0}/{1} SUITES) in {2}s | FAILED={3} MISSING={4}{5} ===" -f $results.Count, $expectedCount, [int]$totalSw.Elapsed.TotalSeconds, $failed, $missing, $modeTag)
$results | Select-Object Suite, Exit, Sec, Tail | Format-Table -AutoSize -Wrap
if ($failed -gt 0 -or $missing -gt 0) { exit 1 } else { exit 0 }
