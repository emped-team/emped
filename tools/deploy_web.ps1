param(
  [string]$Message = "Deploy BioForge HeroCraft PC Landing + Studio (+ Optional Preview)",
  [int]$MediaDays = 7,
  [switch]$AllowHold,
  [string]$GodotPath = "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe",
  [string]$ProjectPath = "C:\dev\emped",
  [string]$VideosRoot = "C:\dev\emped_videos\deliveries",
  [string]$AuditRoot = "C:\dev\emped_ceo_relay\audit",
  [string]$ArtAuditRoot = "C:\dev\emped_ceo_relay\art_audit",
  [string]$WikiRoot = "C:\dev\bioforge_wiki",
  [switch]$GateOnly,
  [Alias("Preview")]
  [switch]$PreviewOnly,
  [switch]$SkipWebExport
)

$ErrorActionPreference = "Stop"

function Fail-DeployGate {
  param([string]$Reason)
  [Console]::Error.WriteLine($Reason)
  exit 1
}

# 0. Auditor / Delivery status gate:
#    - Refuse hold/non-pass deliveries unless -AllowHold is explicitly passed.
#    - When latest delivery is status='pass', directly cross-check external Carbon
#      auditor JSON (<AuditRoot>\<id>.json verdict == 'APPROVE') and, if present,
#      external [ART-AUDITOR] JSON (<ArtAuditRoot>\<id>-art.json verdict == 'APPROVE').
$deliveriesPath = Join-Path $ProjectPath "site\data\deliveries.json"
if (-not (Test-Path $deliveriesPath)) {
  if (-not $AllowHold) {
    Fail-DeployGate ("DEPLOY_BLOCKED: deliveries.json not found at '{0}'. Pass -AllowHold to override." -f $deliveriesPath)
  }
  Write-Host ("DEPLOY_GATE_OK id=none status=missing audit_verdict=NONE art_verdict=NONE allow_hold={0}" -f $AllowHold.IsPresent)
} else {
  $delivJson = Get-Content -Path $deliveriesPath -Raw -Encoding UTF8 | ConvertFrom-Json
  if (-not $delivJson.deliveries -or $delivJson.deliveries.Count -eq 0) {
    if (-not $AllowHold) {
      Fail-DeployGate ("DEPLOY_BLOCKED: deliveries.json at '{0}' contains no delivery entries. Pass -AllowHold to override." -f $deliveriesPath)
    }
    Write-Host ("DEPLOY_GATE_OK id=none status=empty audit_verdict=NONE art_verdict=NONE allow_hold={0}" -f $AllowHold.IsPresent)
  } else {
    $latest = $delivJson.deliveries | Sort-Object -Property id -Descending | Select-Object -First 1
    $auditVerdict = "SKIPPED"
    $artVerdict = "NONE"

    if ($latest.status -ne "pass") {
      if (-not $PreviewOnly) {
        Fail-DeployGate ("DEPLOY_BLOCKED: latest delivery '{0}' has status='{1}'. Official root (/) is protected under HOLD and cannot be overwritten even with -AllowHold; pass -Preview/-PreviewOnly for Founders Preview deploys." -f $latest.id, $latest.status)
      }
      $auditPathHold = Join-Path $AuditRoot ("{0}.json" -f $latest.id)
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
        Fail-DeployGate ("DEPLOY_BLOCKED: latest delivery '{0}' has status='{1}' and external Carbon audit preview_safe={2}. Pass -Preview -AllowHold only when P0=0 preview safety is verified." -f $latest.id, $latest.status, $previewSafeOk)
      }
      $auditVerdict = if ($previewSafeOk) { "PREVIEW_SAFE" } else { "HOLD_OVERRIDE" }
    } else {
      # 0A. Mandatory external Carbon Auditor source JSON cross-check
      $auditPath = Join-Path $AuditRoot ("{0}.json" -f $latest.id)
      if (-not (Test-Path $auditPath)) {
        $auditVerdict = "MISSING"
        if (-not $AllowHold) {
          Fail-DeployGate ("DEPLOY_BLOCKED: delivery '{0}' is marked status='pass' in deliveries.json, but external Carbon auditor JSON is missing: {1}. Refusing unverified deploy without -AllowHold." -f $latest.id, $auditPath)
        }
      } else {
        try {
          $auditObj = Get-Content -Path $auditPath -Raw -Encoding UTF8 | ConvertFrom-Json
          $auditVerdict = [string]$auditObj.verdict
        } catch {
          $auditVerdict = "PARSE_ERROR"
          if (-not $AllowHold) {
            Fail-DeployGate ("DEPLOY_BLOCKED: failed to parse external Carbon auditor JSON '{0}': {1}" -f $auditPath, $_.Exception.Message)
          }
        }
        if ($auditVerdict -cne "APPROVE" -and -not $AllowHold) {
          Fail-DeployGate ("DEPLOY_BLOCKED: delivery '{0}' is marked status='pass' in deliveries.json, but external Carbon auditor JSON '{1}' has verdict='{2}' (expected 'APPROVE'). Refusing deploy without -AllowHold." -f $latest.id, $auditPath, $auditVerdict)
        }
      }

      # 0B. External [ART-AUDITOR] delivery verdict cross-check (enforced whenever <id>-art.json exists)
      $artCandidates = @(
        (Join-Path $ArtAuditRoot ("{0}-art.json" -f $latest.id)),
        (Join-Path $AuditRoot ("{0}-art.json" -f $latest.id))
      )
      $artAuditPath = $artCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1
      if ($artAuditPath) {
        try {
          $artObj = Get-Content -Path $artAuditPath -Raw -Encoding UTF8 | ConvertFrom-Json
          if ($null -ne $artObj.overall_verdict -and [string]$artObj.overall_verdict -ne "") {
            $artVerdict = [string]$artObj.overall_verdict
          } else {
            $artVerdict = [string]$artObj.verdict
          }
        } catch {
          $artVerdict = "PARSE_ERROR"
          if (-not $AllowHold) {
            Fail-DeployGate ("DEPLOY_BLOCKED: failed to parse external [ART-AUDITOR] JSON '{0}': {1}" -f $artAuditPath, $_.Exception.Message)
          }
        }
        if ($artVerdict -cne "APPROVE" -and -not $AllowHold) {
          Fail-DeployGate ("DEPLOY_BLOCKED: delivery '{0}' has external [ART-AUDITOR] JSON '{1}' with verdict='{2}' (expected 'APPROVE'). Refusing deploy without -AllowHold." -f $latest.id, $artAuditPath, $artVerdict)
        }
      }
    }

    Write-Host ("DEPLOY_GATE_OK id={0} status={1} audit_verdict={2} art_verdict={3} allow_hold={4}" -f $latest.id, $latest.status, $auditVerdict, $artVerdict, $AllowHold.IsPresent)
  }
}

if ($GateOnly) {
  exit 0
}

# 1. Optional Best-Effort / Non-Blocking WebGL2 Preview Export (1055_P0: PC Native is primary; web never blocks deploy!)
$buildWeb = Join-Path $ProjectPath "build\web"
if (Test-Path $buildWeb) { Remove-Item -Recurse -Force $buildWeb }
New-Item -ItemType Directory -Force -Path $buildWeb | Out-Null

$srcSha = (git -C $ProjectPath rev-parse --short HEAD).Trim()
$buildStamp = Get-Date -Format "MM/dd HH:mm"
$assetVer = ("{0}_{1}" -f $srcSha, (Get-Date -Format "HHmmss"))
$pckStampPath = Join-Path $ProjectPath "build_stamp.txt"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$webPreviewReady = $false

if (-not $SkipWebExport -and (Test-Path $GodotPath)) {
  $webOut = Join-Path $buildWeb "preview"
  New-Item -ItemType Directory -Force -Path $webOut | Out-Null
  [System.IO.File]::WriteAllText($pckStampPath, ("{0}" -f $srcSha), $utf8NoBom)
  $exp = 1
  try {
    $prevEap = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    & $GodotPath --headless --path $ProjectPath --export-release "Web" "build/web/preview/index.html"
    $exp = $LASTEXITCODE
    $ErrorActionPreference = $prevEap
  } catch {
    Write-Warning ("WEB_PREVIEW_BEST_EFFORT_EXCEPTION (non-blocking per 1055_P0): {0}" -f $_.Exception.Message)
    $exp = 1
  } finally {
    Remove-Item -Path $pckStampPath -Force -ErrorAction SilentlyContinue
  }
  Write-Host ("WEB_PREVIEW_EXPORT_EXIT={0} (non-blocking)" -f $exp)
  $indexHtmlPath = Join-Path $webOut "index.html"
  if ($exp -eq 0 -and (Test-Path $indexHtmlPath)) {
    $rawHtml = Get-Content -Path $indexHtmlPath -Raw -Encoding UTF8
    $placeholderBadge = '<div id="herocraft-build-badge" aria-hidden="true">HeroCraft · DEV</div>'
    $stampedBadge = ('<div id="herocraft-build-badge" class="is-preview-badge" aria-hidden="true">[WEB QUICK-CHECK · {0} · {1}]</div>' -f $buildStamp, $srcSha)
    $patchedHtml = $rawHtml.Replace("__ASSET_VER_PLACEHOLDER__", $assetVer).Replace('<script src="index.js"></script>', ('<script src="index.js?v={0}"></script>' -f $assetVer))
    if ($patchedHtml.Contains($placeholderBadge)) {
      $patchedHtml = $patchedHtml.Replace($placeholderBadge, $stampedBadge)
    }
    [System.IO.File]::WriteAllText($indexHtmlPath, $patchedHtml, $utf8NoBom)
    $webPreviewReady = $true
    Write-Host ("WEB_PREVIEW_READY stamp='{0}' sha={1} asset_ver={2}" -f $buildStamp, $srcSha, $assetVer)
  } else {
    Write-Warning "WEB_PREVIEW_BEST_EFFORT_SKIPPED: WebGL2 export failed or skipped (non-blocking per 1055_P0 PC Native Primary)."
    if (Test-Path $webOut) { Remove-Item -Recurse -Force $webOut }
  }
} else {
  Write-Host ("WEB_PREVIEW_SKIPPED skip_flag={0}" -f $SkipWebExport.IsPresent)
}

New-Item -ItemType File -Force -Path (Join-Path $buildWeb ".nojekyll") | Out-Null

# 1B. Full Karpathy Wiki dist/ Auto-Sync (lint + build + copy dist/* + brand sanitize)
$wikiBuildScript = Join-Path $WikiRoot "tools\build_html.py"
$wikiLintScript = Join-Path $WikiRoot "tools\lint_wiki.py"
$wikiDistDir = Join-Path $WikiRoot "dist"
if (Test-Path $wikiBuildScript) {
  $siteWikiDst = Join-Path $ProjectPath "site\learning\wiki"
  $siteWikiIndex = Join-Path $siteWikiDst "index.html"
  $wikiLintOk = $true
  $prevPyDontWrite = $env:PYTHONDONTWRITEBYTECODE
  try {
    $env:PYTHONDONTWRITEBYTECODE = "1"
    if (Test-Path $wikiLintScript) {
      py $wikiLintScript
      if ($LASTEXITCODE -ne 0) {
        if (Test-Path $siteWikiIndex) {
          Write-Warning ("WIKI_SYNC_SKIPPED_MID_EDIT: Karpathy Wiki lint returned exit={0} (external bioforge_wiki likely mid-edit) — keeping last-known-good {1}" -f $LASTEXITCODE, $siteWikiDst)
          $wikiLintOk = $false
        } else {
          Fail-DeployGate ("DEPLOY_BLOCKED: Karpathy Wiki lint failed (exit={0}): {1}" -f $LASTEXITCODE, $wikiLintScript)
        }
      }
    }
    if ($wikiLintOk) {
      py $wikiBuildScript
      if ($LASTEXITCODE -ne 0) {
        Fail-DeployGate ("DEPLOY_BLOCKED: Karpathy Wiki build failed (exit={0}): {1}" -f $LASTEXITCODE, $wikiBuildScript)
      }
    }
  } finally {
    if ($null -eq $prevPyDontWrite) {
      Remove-Item Env:PYTHONDONTWRITEBYTECODE -ErrorAction SilentlyContinue
    } else {
      $env:PYTHONDONTWRITEBYTECODE = $prevPyDontWrite
    }
  }
  if ($wikiLintOk) {
    if (-not (Test-Path $wikiDistDir)) {
      Fail-DeployGate ("DEPLOY_BLOCKED: Karpathy Wiki dist directory not found: {0}" -f $wikiDistDir)
    }
    if (Test-Path $siteWikiDst) { Remove-Item -Recurse -Force $siteWikiDst }
    New-Item -ItemType Directory -Force -Path $siteWikiDst | Out-Null
    Get-ChildItem -Path $wikiDistDir -Force | Where-Object { -not $_.Name.StartsWith("_") } | ForEach-Object {
      Copy-Item -Path $_.FullName -Destination $siteWikiDst -Recurse -Force
    }
    if (Test-Path $siteWikiIndex) {
      py -c "import pathlib, sys; sys.path.insert(0, r'C:\dev\emped\tools'); import generate_studio_live_data as g; p = pathlib.Path(r'$siteWikiIndex'); p.write_text(g.inject_wiki_3tab_chrome(p.read_text(encoding='utf-8', errors='replace')), encoding='utf-8')"
      if ($LASTEXITCODE -ne 0) {
        Fail-DeployGate ("DEPLOY_BLOCKED: Wiki 3-tab chrome injection failed (exit={0})" -f $LASTEXITCODE)
      }
    }
    $wikiFigDir = Join-Path $siteWikiDst "assets\figures"
    $wikiFigCount = if (Test-Path $wikiFigDir) { (Get-ChildItem -Path $wikiFigDir -Filter "*.png" -File).Count } else { 0 }
    Write-Host ("WIKI_SYNC_OK figures={0} dst={1}" -f $wikiFigCount, $siteWikiDst)
  }
}

# 2. Copy site/ into build/web/studio/ (excluding .gdignore)
$studioDst = Join-Path $buildWeb "studio"
New-Item -ItemType Directory -Force -Path $studioDst | Out-Null
Get-ChildItem -Path (Join-Path $ProjectPath "site") -Force | Where-Object { $_.Name -ne ".gdignore" } | ForEach-Object {
  Copy-Item -Path $_.FullName -Destination $studioDst -Recurse -Force
}

# 3. Inject delivery report media from out-of-repo C:\dev\emped_videos\deliveries\<id>\media (recent $MediaDays days only)
$cutoff = (Get-Date).Date.AddDays(-$MediaDays)
$injectedCount = 0
if (Test-Path $VideosRoot) {
  Get-ChildItem -Path $VideosRoot -Directory | ForEach-Object {
    $idName = $_.Name
    if ($idName -match '^(\d{4}-\d{2}-\d{2})') {
      $dParsed = [datetime]::ParseExact($matches[1], 'yyyy-MM-dd', $null)
      if ($dParsed -ge $cutoff) {
        $srcMedia = Join-Path $_.FullName "media"
        $dstReport = Join-Path $studioDst ("reports\" + $idName)
        if ((Test-Path $srcMedia) -and (Test-Path $dstReport)) {
          $dstMedia = Join-Path $dstReport "media"
          New-Item -ItemType Directory -Force -Path $dstMedia | Out-Null
          Get-ChildItem -Path $srcMedia -File | ForEach-Object {
            if ($_.Extension -eq ".mp4" -and $_.Length -gt 3145728) {
              Write-Error ("Media size > 3MB limit: {0} ({1} bytes)" -f $_.FullName, $_.Length)
              exit 1
            }
            Copy-Item -Path $_.FullName -Destination $dstMedia -Force
            $injectedCount += 1
          }
          Write-Host "INJECTED_MEDIA id=$idName files=$injectedCount"
        }
      }
    }
  }
}

# 4. Stage clean temporary git directory and push to emped-team/emped (gh-pages — sole deployment target)
function Invoke-GitPushWithRetry {
  param([string]$RemoteUrl, [string]$Refspec)
  git -c http.version=HTTP/1.1 -c http.postBuffer=524288000 push -4 --force $RemoteUrl $Refspec
  $rc = $LASTEXITCODE
  if ($rc -ne 0) {
    Start-Sleep -Seconds 3
    git -c http.version=HTTP/1.1 -c http.postBuffer=524288000 push -4 --force $RemoteUrl $Refspec
    $rc = $LASTEXITCODE
  }
  return $rc
}

$ts = Get-Date -Format "yyyyMMdd_HHmmss"
$tmp = Join-Path $env:TEMP ("emped_deploy_" + $ts)
if (Test-Path $tmp) { Remove-Item -Recurse -Force $tmp }

if ($PreviewOnly) {
  # Scenario B (-PreviewOnly): Preserve existing official root untouched under HOLD,
  # and update /studio/ (latest honest report & Windows .exe links) + optional /preview/ quick-check build.
  git -c http.version=HTTP/1.1 clone --depth 1 --branch gh-pages "https://github.com/emped-team/emped.git" $tmp
  if ($LASTEXITCODE -ne 0) {
    Fail-DeployGate "DEPLOY_BLOCKED: failed to clone existing gh-pages branch for -PreviewOnly staging."
  }
  if ($webPreviewReady) {
    $previewDst = Join-Path $tmp "preview"
    if (Test-Path $previewDst) { Remove-Item -Recurse -Force $previewDst }
    New-Item -ItemType Directory -Force -Path $previewDst | Out-Null
    Copy-Item -Path (Join-Path $buildWeb "preview\*") -Destination $previewDst -Recurse -Force
  }
  $tmpStudio = Join-Path $tmp "studio"
  if (Test-Path $tmpStudio) { Remove-Item -Recurse -Force $tmpStudio }
  New-Item -ItemType Directory -Force -Path $tmpStudio | Out-Null
  $studioSubSrc = Join-Path $studioDst "studio"
  if (Test-Path $studioSubSrc) {
    Copy-Item -Path (Join-Path $studioSubSrc "*") -Destination $tmpStudio -Recurse -Force
  }
  foreach ($sharedDir in @("assets", "blog", "data", "learning", "reports")) {
    $srcSub = Join-Path $studioDst $sharedDir
    if (Test-Path $srcSub) {
      Copy-Item -Path $srcSub -Destination $tmpStudio -Recurse -Force
    }
  }
  New-Item -ItemType File -Force -Path (Join-Path $tmp ".nojekyll") | Out-Null

  Push-Location $tmp
  git config user.name "EMPED Studio Bot"
  git config user.email "emped-team@users.noreply.github.com"
  git add -A
  if (git status --porcelain) {
    git commit -m $Message | Out-Null
  }
  $sha = (git rev-parse --short HEAD)

  $e1 = Invoke-GitPushWithRetry -RemoteUrl "https://github.com/emped-team/emped.git" -Refspec "HEAD:gh-pages"
  Pop-Location
} else {
  # Scenario A (Official 3-Tab Hub: / = HeroCraft Game Landing, /studio/ = Live Studio Board, /learning/wiki/ = Knowledge Lab):
  # Copy site/* to root ($tmp), keeping $tmp/studio/index.html intact as Tab 2,
  # and mirror shared subdirs (assets/blog/data/learning/reports) under $tmp/studio/ for legacy /studio/* link compatibility.
  New-Item -ItemType Directory -Force -Path $tmp | Out-Null
  Copy-Item -Path (Join-Path $studioDst "*") -Destination $tmp -Recurse -Force
  $tmpStudio = Join-Path $tmp "studio"
  New-Item -ItemType Directory -Force -Path $tmpStudio | Out-Null
  foreach ($sharedDir in @("assets", "blog", "data", "learning", "reports")) {
    $srcSub = Join-Path $studioDst $sharedDir
    if (Test-Path $srcSub) {
      Copy-Item -Path $srcSub -Destination $tmpStudio -Recurse -Force
    }
  }
  if ($webPreviewReady) {
    $previewDst = Join-Path $tmp "preview"
    New-Item -ItemType Directory -Force -Path $previewDst | Out-Null
    Copy-Item -Path (Join-Path $buildWeb "preview\*") -Destination $previewDst -Recurse -Force
  }
  New-Item -ItemType File -Force -Path (Join-Path $tmp ".nojekyll") | Out-Null

  Push-Location $tmp
  git init -b main | Out-Null
  git config user.name "EMPED Studio Bot"
  git config user.email "emped-team@users.noreply.github.com"
  git add -A
  git commit -m $Message | Out-Null
  $sha = (git rev-parse --short HEAD)

  $e1 = Invoke-GitPushWithRetry -RemoteUrl "https://github.com/emped-team/emped.git" -Refspec "main:gh-pages"
  Pop-Location
}

Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
Write-Host "DEPLOY_SHA=$sha DEPLOY_MODE=$(if ($PreviewOnly) {'PREVIEW_ONLY'} else {'PC_LANDING_OFFICIAL'}) WEB_PREVIEW=$webPreviewReady DEPLOY_EXIT=$e1 MEDIA_FILES=$injectedCount"
if ($e1 -ne 0) { exit 1 }
exit 0
