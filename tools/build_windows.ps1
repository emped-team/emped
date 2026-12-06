param(
  [string]$Message = "BioForge HeroCraft Windows PC Native Build (Forward+ / Vulkan)",
  [switch]$AllowHold,
  [switch]$GateOnly,
  [switch]$PublishRelease,
  [string]$ReleaseTag = "preview-win64",
  [string]$Repo = "emped-team/emped",
  [string]$GodotPath = "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe",
  [string]$ProjectPath = "C:\dev\emped",
  [string]$AuditRoot = "C:\dev\emped_ceo_relay\audit",
  [string]$ArtAuditRoot = "C:\dev\emped_ceo_relay\art_audit"
)

$ErrorActionPreference = "Stop"

function Fail-BuildGate {
  param([string]$Reason)
  [Console]::Error.WriteLine($Reason)
  exit 1
}

# 0. Dual Carbon Auditor integrity gate (enforced on -PublishRelease or -GateOnly unless -AllowHold is passed)
$deliveriesPath = Join-Path $ProjectPath "site\data\deliveries.json"
$latestId = "local"
$latestStatus = "unknown"
$auditVerdict = "SKIPPED"
$artVerdict = "NONE"

if ($PublishRelease -or $GateOnly) {
  if (-not (Test-Path $deliveriesPath)) {
    if (-not $AllowHold) {
      Fail-BuildGate ("WIN_RELEASE_BLOCKED: deliveries.json not found at '{0}'. Pass -AllowHold to override." -f $deliveriesPath)
    }
  } else {
    $delivJson = Get-Content -Path $deliveriesPath -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($delivJson.deliveries -and $delivJson.deliveries.Count -gt 0) {
      $latest = $delivJson.deliveries | Sort-Object -Property id -Descending | Select-Object -First 1
      $latestId = [string]$latest.id
      $latestStatus = [string]$latest.status
      if ($latestStatus -ne "pass") {
        $auditPathHold = Join-Path $AuditRoot ("{0}.json" -f $latestId)
        $previewSafeOk = $false
        if (Test-Path $auditPathHold) {
          try {
            $auditHoldObj = Get-Content -Path $auditPathHold -Raw -Encoding UTF8 | ConvertFrom-Json
            $previewSafeOk = [bool]$auditHoldObj.preview_safe
          } catch {
            $previewSafeOk = $false
          }
        }
        if (-not $previewSafeOk -and -not $AllowHold) {
          Fail-BuildGate ("WIN_RELEASE_BLOCKED: latest delivery '{0}' has status='{1}' and preview_safe={2}. Pass -AllowHold only for founders preview uploads." -f $latestId, $latestStatus, $previewSafeOk)
        }
        $auditVerdict = if ($previewSafeOk) { "PREVIEW_SAFE" } else { "HOLD_OVERRIDE" }
      } else {
        $auditPath = Join-Path $AuditRoot ("{0}.json" -f $latestId)
        if (-not (Test-Path $auditPath)) {
          $auditVerdict = "MISSING"
          if (-not $AllowHold) {
            Fail-BuildGate ("WIN_RELEASE_BLOCKED: delivery '{0}' is marked pass, but external Carbon auditor JSON is missing: {1}" -f $latestId, $auditPath)
          }
        } else {
          $auditObj = Get-Content -Path $auditPath -Raw -Encoding UTF8 | ConvertFrom-Json
          $auditVerdict = [string]$auditObj.verdict
          if ($auditVerdict -cne "APPROVE" -and -not $AllowHold) {
            Fail-BuildGate ("WIN_RELEASE_BLOCKED: Carbon auditor verdict='{0}' (expected APPROVE) for '{1}'." -f $auditVerdict, $latestId)
          }
        }
        $artCandidates = @(
          (Join-Path $ArtAuditRoot ("{0}-art.json" -f $latestId)),
          (Join-Path $AuditRoot ("{0}-art.json" -f $latestId))
        )
        $artAuditPath = $artCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1
        if ($artAuditPath) {
          $artObj = Get-Content -Path $artAuditPath -Raw -Encoding UTF8 | ConvertFrom-Json
          if ($null -ne $artObj.overall_verdict -and [string]$artObj.overall_verdict -ne "") {
            $artVerdict = [string]$artObj.overall_verdict
          } else {
            $artVerdict = [string]$artObj.verdict
          }
          if ($artVerdict -cne "APPROVE" -and -not $AllowHold) {
            Fail-BuildGate ("WIN_RELEASE_BLOCKED: ART-AUDITOR verdict='{0}' (expected APPROVE) for '{1}'." -f $artVerdict, $latestId)
          }
        }
      }
    }
  }
  Write-Host ("WIN_BUILD_GATE_OK id={0} status={1} audit_verdict={2} art_verdict={3} allow_hold={4}" -f $latestId, $latestStatus, $auditVerdict, $artVerdict, $AllowHold.IsPresent)
}

if ($GateOnly) {
  exit 0
}

if (-not (Test-Path $GodotPath)) {
  Fail-BuildGate ("Godot console executable not found: {0}" -f $GodotPath)
}

# Ensure build/.gdignore exists so Godot never imports build/windows
$buildRoot = Join-Path $ProjectPath "build"
New-Item -ItemType Directory -Force -Path $buildRoot | Out-Null
$gdignorePath = Join-Path $buildRoot ".gdignore"
if (-not (Test-Path $gdignorePath)) {
  New-Item -ItemType File -Force -Path $gdignorePath | Out-Null
}

$buildWin = Join-Path $buildRoot "windows"
if (Test-Path $buildWin) {
  Get-ChildItem -Path $buildWin -Force | Remove-Item -Recurse -Force
} else {
  New-Item -ItemType Directory -Force -Path $buildWin | Out-Null
}

# 1. Stamp ephemeral build_stamp.txt BEFORE export (embedded into HeroCraft.exe PCK, deleted in finally)
$srcSha = (git -C $ProjectPath rev-parse --short HEAD).Trim()
$buildStamp = Get-Date -Format "yyyy-MM-dd HH:mm KST"
$pckStampPath = Join-Path $ProjectPath "build_stamp.txt"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($pckStampPath, ("{0}" -f $srcSha), $utf8NoBom)

$exePath = Join-Path $buildWin "HeroCraft.exe"
$exp = 1
try {
  & $GodotPath --headless --path $ProjectPath --export-release "Windows Desktop" "build/windows/HeroCraft.exe"
  $exp = $LASTEXITCODE
} finally {
  Remove-Item -Path $pckStampPath -Force -ErrorAction SilentlyContinue
}
Write-Host ("WIN_EXPORT_EXIT={0}" -f $exp)
if ($exp -ne 0) {
  Fail-BuildGate ("WIN_EXPORT_FAILED exit={0}" -f $exp)
}
if (-not (Test-Path $exePath)) {
  Fail-BuildGate ("WIN_EXPORT_MISSING_EXE: {0}" -f $exePath)
}

$exeSizeMB = [Math]::Round(((Get-Item $exePath).Length / 1MB), 2)
Write-Host ("WIN_EXE_READY path={0} size_mb={1} sha={2}" -f $exePath, $exeSizeMB, $srcSha)

# 1b. Generate OpenGL3 compatibility mode batch launcher (prevents crashes on iGPU / laptops)
$compatBatPath = Join-Path $buildWin "HeroCraft_호환모드_실행.bat"
$compatBatLines = @(
  "@echo off",
  "chcp 65001 >nul",
  "title HeroCraft - OpenGL3 호환모드 (내장그래픽·노트북 튕김 방지용)",
  "echo =====================================================================",
  "echo  HeroCraft OpenGL3 호환모드 (내장그래픽·노트북 튕김 방지용)",
  "echo  기본 실행(HeroCraft.exe)에서 화면 튕김/드라이버 오류가 날 때 사용하세요.",
  "echo =====================================================================",
  'start "" "%~dp0HeroCraft.exe" --rendering-driver opengl3 --rendering-method gl_compatibility %*',
  "exit /b 0"
)
$compatBatContent = ($compatBatLines -join "`r`n") + "`r`n"
[System.IO.File]::WriteAllText($compatBatPath, $compatBatContent, $utf8NoBom)
Write-Host ("WIN_COMPAT_BAT_READY path={0}" -f $compatBatPath)

# 2. Mandatory Self-Boot Smoke Tests (GUI subsystem exe requires Start-Process -Wait so file handle closes cleanly!)
$smokeProc = Start-Process -FilePath $exePath -ArgumentList "--headless","--quit-after","2" -Wait -PassThru -NoNewWindow
$smokeHeadless = $smokeProc.ExitCode
Write-Host ("WIN_SMOKE_HEADLESS_EXIT={0}" -f $smokeHeadless)
if ($smokeHeadless -ne 0) {
  Fail-BuildGate ("WIN_SMOKE_HEADLESS_FAILED exit={0}" -f $smokeHeadless)
}

# Wait briefly for Windows Defender / OS handle release before zipping
Start-Sleep -Milliseconds 600

# 3. Package HeroCraft-win64.zip using .NET ZipArchive with FileShare.ReadWrite (immune to Windows Defender exclusive-lock race!)
#    Includes HeroCraft.exe, HeroCraft_호환모드_실행.bat, and any exported DLLs at root or subfolders (e.g. D3D12/ Agility SDK DLLs).
$zipPath = Join-Path $buildWin "HeroCraft-win64.zip"
if (Test-Path $zipPath) { Remove-Item -Force $zipPath }
$buildWinFull = ([System.IO.Path]::GetFullPath($buildWin)).TrimEnd('\', '/') + [System.IO.Path]::DirectorySeparatorChar
$pkgFiles = @(Get-ChildItem -Path $buildWin -File -Recurse | Where-Object { $_.Extension -ne ".zip" } | Sort-Object FullName)
if (-not $pkgFiles -or $pkgFiles.Count -eq 0) {
  Fail-BuildGate "WIN_PACKAGE_EMPTY: no files found in build/windows"
}
$dllFiles = @($pkgFiles | Where-Object { $_.Extension -ieq ".dll" })
$hasCompatBat = @($pkgFiles | Where-Object { $_.Name -eq "HeroCraft_호환모드_실행.bat" }).Count -gt 0
if (-not $hasCompatBat) {
  Fail-BuildGate ("WIN_PACKAGE_MISSING_COMPAT_BAT: {0}" -f $compatBatPath)
}
Add-Type -AssemblyName System.IO.Compression
$zipFs = [System.IO.File]::Open($zipPath, [System.IO.FileMode]::Create, [System.IO.FileAccess]::ReadWrite, [System.IO.FileShare]::None)
try {
  $zipArc = New-Object System.IO.Compression.ZipArchive($zipFs, [System.IO.Compression.ZipArchiveMode]::Create, $false, [System.Text.Encoding]::UTF8)
  try {
    foreach ($pf in $pkgFiles) {
      $fullPath = [System.IO.Path]::GetFullPath($pf.FullName)
      if (-not $fullPath.StartsWith($buildWinFull, [System.StringComparison]::OrdinalIgnoreCase)) {
        Fail-BuildGate ("WIN_PACKAGE_PATH_OUTSIDE_ROOT: {0}" -f $fullPath)
      }
      $entryName = $fullPath.Substring($buildWinFull.Length).Replace('\', '/')
      $entry = $zipArc.CreateEntry($entryName, [System.IO.Compression.CompressionLevel]::Optimal)
      $entryStream = $entry.Open()
      try {
        $inFs = [System.IO.File]::Open($pf.FullName, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
        try {
          $inFs.CopyTo($entryStream)
        } finally {
          $inFs.Dispose()
        }
      } finally {
        $entryStream.Dispose()
      }
    }
  } finally {
    $zipArc.Dispose()
  }
} finally {
  $zipFs.Dispose()
}
$zipSizeMB = [Math]::Round(((Get-Item $zipPath).Length / 1MB), 2)
Write-Host ("WIN_ZIP_READY path={0} size_mb={1} files={2} dlls={3} compat_bat={4}" -f $zipPath, $zipSizeMB, $pkgFiles.Count, $dllFiles.Count, $hasCompatBat)

# 4. Optional GitHub Releases rolling upload (preview-win64 -> permanent 1-click download URL)
$releaseUrl = ("https://github.com/{0}/releases/download/{1}/HeroCraft-win64.zip" -f $Repo, $ReleaseTag)
if ($PublishRelease) {
  $ghCmd = Get-Command gh -ErrorAction SilentlyContinue
  if (-not $ghCmd) {
    Fail-BuildGate "WIN_RELEASE_FAILED: gh CLI not found on PATH."
  }
  $releaseNotes = @(
    ("## BioForge × HeroCraft — Windows PC Native Build (`Forward+` / Vulkan)"),
    "",
    ("- **Build Stamp:** `{0}` (`{1}`)" -f $buildStamp, $srcSha),
    ("- **Delivery ID / Gate:** `{0}` (`status={1}`, `audit={2}`, `art={3}`)" -f $latestId, $latestStatus, $auditVerdict, $artVerdict),
    ("- **Binary:** `HeroCraft.exe` (`{0} MB`, single embedded `.pck`) + `HeroCraft_호환모드_실행.bat` (OpenGL3) · Package: `HeroCraft-win64.zip` (`{1} MB`)" -f $exeSizeMB, $zipSizeMB),
    ("- **Renderer:** Godot 4.7.2 `Forward+` (Vulkan default + D3D12 Agility SDK bundled + OpenGL3 compat bat, `2x MSAA + FXAA`, `2048px` Soft Shadows, Jolt Physics)"),
    ("- **Controls:** 방향키(이동/대시) · `C`(약공격) · `X`(강공격/홀드 차징) · `X+C`(가드) · `V`(점프/VV 공중탈출) · `Z`(락온/필살기)"),
    ("- **Note:** {0}" -f $Message)
  ) -join "`n"

  $notesFile = Join-Path $env:TEMP ("herocraft_release_notes_" + $srcSha + ".md")
  [System.IO.File]::WriteAllText($notesFile, $releaseNotes, $utf8NoBom)

  $prevEap = $ErrorActionPreference
  $ErrorActionPreference = "Continue"
  & gh release view $ReleaseTag --repo $Repo *> $null
  $relExists = ($LASTEXITCODE -eq 0)
  $ErrorActionPreference = $prevEap

  try {
    if ($relExists) {
      & gh release upload $ReleaseTag $zipPath --clobber --repo $Repo
      if ($LASTEXITCODE -ne 0) { Fail-BuildGate ("WIN_RELEASE_UPLOAD_FAILED exit={0}" -f $LASTEXITCODE) }
      & gh release edit $ReleaseTag --repo $Repo --title ("HeroCraft Windows PC Native ({0} · {1})" -f $buildStamp, $srcSha) --notes-file $notesFile
      if ($LASTEXITCODE -ne 0) { Fail-BuildGate ("WIN_RELEASE_EDIT_FAILED exit={0}" -f $LASTEXITCODE) }
    } else {
      & gh release create $ReleaseTag $zipPath --repo $Repo --prerelease --title ("HeroCraft Windows PC Native ({0} · {1})" -f $buildStamp, $srcSha) --notes-file $notesFile
      if ($LASTEXITCODE -ne 0) { Fail-BuildGate ("WIN_RELEASE_CREATE_FAILED exit={0}" -f $LASTEXITCODE) }
    }
  } finally {
    Remove-Item -Path $notesFile -Force -ErrorAction SilentlyContinue
  }
  Write-Host ("WIN_RELEASE_PUBLISHED tag={0} url={1}" -f $ReleaseTag, $releaseUrl)
}

Write-Host ("WIN_BUILD_DONE sha={0} exe_mb={1} zip_mb={2} published={3} url={4}" -f $srcSha, $exeSizeMB, $zipSizeMB, $PublishRelease.IsPresent, $releaseUrl)
exit 0
