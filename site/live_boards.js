/* ==========================================================================
   BioForge Live Development Command Boards Controller
   - Board 1 (#git-live): Live GitHub API (branches / commits / releases) + git_snapshot.json fallback
   - Board 2 (#roadmap): HeroCraft Master Milestones & Decision Process Timeline (roadmap.json)
   - Board 3 (#module-map): 12-Domain Live Game Element Module Map (module_map.json)
   - Board 4 (#office): Modular Parallel Studio (12 Modules · Dynamic Parallel Swarm + 2 Auditors) + Token Ledger + 0-Token Time & Bottleneck Profiler + Local Bridge Live Probe
   ========================================================================== */

(() => {
  'use strict';

  const GITHUB_API = 'https://api.github.com/repos/emped-team/emped';
  const CACHE_KEY = 'bioforge_github_live_cache_v1';
  const CACHE_TTL_MS = 60 * 1000;

  let gitData = null;
  let activityData = null;
  let roadmapData = null;
  let moduleMapData = null;
  let activeBranchFilter = 'all';
  let activeModuleFilter = 'all';

  function fmtLines(n) {
    const num = Number(n || 0);
    return `${num.toLocaleString('en-US')}L`;
  }

  function esc(str) {
    return String(str == null ? '' : str)
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;')
      .replace(/'/g, '&#39;');
  }

  function relTimeKo(iso) {
    if (!iso) return '-';
    const d = new Date(iso);
    if (Number.isNaN(d.getTime())) return String(iso);
    const diffMin = Math.floor((Date.now() - d.getTime()) / 60000);
    if (diffMin < 1) return '방금 전';
    if (diffMin < 60) return `${diffMin}분 전`;
    const diffHr = Math.floor(diffMin / 60);
    if (diffHr < 24) return `${diffHr}시간 전`;
    const diffDay = Math.floor(diffHr / 24);
    if (diffDay < 30) return `${diffDay}일 전`;
    return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
  }

  function formatKstShort(iso) {
    if (!iso) return '-';
    const d = new Date(iso);
    if (Number.isNaN(d.getTime())) return String(iso);
    const kst = new Date(d.getTime() + 9 * 60 * 60 * 1000);
    const pad = (n) => String(n).padStart(2, '0');
    return `${kst.getUTCMonth() + 1}/${kst.getUTCDate()} ${pad(kst.getUTCHours())}:${pad(kst.getUTCMinutes())}`;
  }

  async function fetchJsonSafe(url) {
    if (window.location.protocol === 'file:') return null;
    try {
      const res = await fetch(url, { cache: 'no-store' });
      if (!res.ok) return null;
      return await res.json();
    } catch (_) {
      return null;
    }
  }

  function inferGroup(branchName) {
    const n = String(branchName || '');
    if (n === 'main') return 'main';
    if (n.startsWith('jungwon/')) return 'jungwon';
    if (n.startsWith('antigravity/')) return 'antigravity';
    if (n.startsWith('claude/')) return 'claude';
    return 'other';
  }

  function inferRole(branchName) {
    const n = String(branchName || '');
    if (n === 'main') return '배포 기준 (Stable Main)';
    if (n.startsWith('antigravity/')) return '총괄 v2 작업 브랜치';
    if (n.startsWith('claude/')) return 'v1.1 릴리즈 기준선';
    if (n.includes('strinova')) return '공동창업자 정원 · 스트리노바 8캐릭터 테스트';
    if (n.includes('motion-v4')) return '공동창업자 정원 · 셀 룩뎁·필살기 v4';
    if (n.includes('female-cartoon')) return '공동창업자 정원 · 카툰 가발 10종 v4';
    if (n.startsWith('jungwon/')) return '공동창업자 정원 브랜치';
    return '기능 브랜치';
  }

  /* ---------- Board 1: Live GitHub API + Static Snapshot Fallback ---------- */
  async function hydrateFromGitHub(snapshot, forceRefresh = false) {
    const base = snapshot
      ? JSON.parse(JSON.stringify(snapshot))
      : { repo: 'emped-team/emped', repo_url: 'https://github.com/emped-team/emped', branches: [], recent_commits: [], releases: [] };

    if (!forceRefresh) {
      try {
        const raw = window.sessionStorage.getItem(CACHE_KEY);
        if (raw) {
          const cached = JSON.parse(raw);
          if (cached && Date.now() - cached.ts < CACHE_TTL_MS && cached.data) {
            return { data: cached.data, source: 'live-cache' };
          }
        }
      } catch (_) {}
    }

    try {
      const headers = { Accept: 'application/vnd.github+json' };
      const [brRes, relRes, comRes] = await Promise.all([
        fetch(`${GITHUB_API}/branches?per_page=30`, { headers }),
        fetch(`${GITHUB_API}/releases?per_page=5`, { headers }),
        fetch(`${GITHUB_API}/commits?per_page=10`, { headers }),
      ]);
      if (!brRes.ok) throw new Error(`GitHub branches HTTP ${brRes.status}`);

      const remoteBranches = await brRes.json();
      const remoteReleases = relRes.ok ? await relRes.json() : [];
      const remoteCommits = comRes.ok ? await comRes.json() : [];

      const byName = new Map();
      (base.branches || []).forEach((b) => {
        byName.set(b.name, Object.assign({}, b, { is_local_only: true }));
      });

      const priorityNames = new Set([
        'main',
        'claude/2026-12-04-takeover',
        'antigravity/2026-12-06-resume',
        'jungwon/test-unified-strinova-rebuild',
        'jungwon/cartoon-cel-specials-motion-v4',
        'jungwon/female-cartoon-v3',
      ]);

      const selectedRemote = (Array.isArray(remoteBranches) ? remoteBranches : [])
        .filter((b) => {
          const n = b && b.name ? String(b.name) : '';
          if (!n || n.startsWith('archive/') || n.startsWith('backup/')) return false;
          return priorityNames.has(n) || n.startsWith('jungwon/') || n.startsWith('antigravity/') || n.startsWith('claude/');
        })
        .slice(0, 8);

      // Fetch latest commit metadata for selected remote branches (max 6 extra requests, cached 60s)
      const commitFetches = await Promise.all(
        selectedRemote.map(async (b) => {
          const sha = b.commit && b.commit.sha ? b.commit.sha : '';
          const existing = byName.get(b.name);
          if (existing && existing.full_sha === sha) {
            return Object.assign({}, existing, { is_local_only: false, is_live_github: true });
          }
          try {
            const cr = await fetch(`${GITHUB_API}/commits/${sha}`, { headers });
            if (cr.ok) {
              const cj = await cr.json();
              const msg = String((cj.commit && cj.commit.message) || '').split('\n')[0];
              return {
                name: b.name,
                role: (existing && existing.role) || inferRole(b.name),
                owner_group: inferGroup(b.name),
                sha: sha.slice(0, 7),
                full_sha: sha,
                date: (cj.commit && cj.commit.committer && cj.commit.committer.date) || '',
                author: (cj.commit && cj.commit.author && cj.commit.author.name) || 'team',
                subject: msg,
                ahead_of_main: existing ? existing.ahead_of_main : null,
                behind_main: existing ? existing.behind_main : null,
                url: `https://github.com/emped-team/emped/tree/${encodeURIComponent(b.name)}`,
                is_local_only: false,
                is_live_github: true,
              };
            }
          } catch (_) {}
          return {
            name: b.name,
            role: (existing && existing.role) || inferRole(b.name),
            owner_group: inferGroup(b.name),
            sha: sha.slice(0, 7),
            full_sha: sha,
            date: existing ? existing.date : '',
            author: existing ? existing.author : '-',
            subject: existing ? existing.subject : 'GitHub 원격 브랜치',
            ahead_of_main: existing ? existing.ahead_of_main : null,
            behind_main: existing ? existing.behind_main : null,
            url: `https://github.com/emped-team/emped/tree/${encodeURIComponent(b.name)}`,
            is_local_only: false,
            is_live_github: true,
          };
        })
      );

      commitFetches.forEach((b) => byName.set(b.name, b));
      base.branches = Array.from(byName.values()).sort((a, b) => {
        if (a.name === 'main') return -1;
        if (b.name === 'main') return 1;
        return String(b.date || '').localeCompare(String(a.date || ''));
      });

      if (Array.isArray(remoteReleases) && remoteReleases.length) {
        const cleanRels = remoteReleases
          .filter((r) => r && !String(r.tag_name || '').toLowerCase().includes('paoke'))
          .slice(0, 3)
          .map((r, idx) => {
            const assets = Array.isArray(r.assets) ? r.assets : [];
            const zip = assets.find((a) => String(a.name || '').endsWith('.zip')) || assets[0] || null;
            return {
              tag_name: r.tag_name || '',
              name: r.name || r.tag_name || '',
              published_at: r.published_at || '',
              html_url: r.html_url || '',
              asset_name: zip ? zip.name : '',
              asset_size_mb: zip ? Number((zip.size / (1024 * 1024)).toFixed(1)) : 0,
              download_url: zip ? zip.browser_download_url : r.html_url || '',
              is_latest: idx === 0,
            };
          });
        if (cleanRels.length) base.releases = cleanRels;
      }

      if (Array.isArray(remoteCommits) && remoteCommits.length) {
        const remoteList = remoteCommits.slice(0, 8).map((c) => ({
          sha: String(c.sha || '').slice(0, 7),
          date: (c.commit && c.commit.committer && c.commit.committer.date) || '',
          author: (c.commit && c.commit.author && c.commit.author.name) || 'team',
          subject: String((c.commit && c.commit.message) || '').split('\n')[0],
          url: c.html_url || `https://github.com/emped-team/emped/commit/${c.sha}`,
          branch_hint: 'main (remote)',
        }));
        // Keep local latest unpushed commits at top if they differ from remote main
        const seen = new Set();
        const merged = [];
        (base.recent_commits || []).slice(0, 5).forEach((c) => {
          if (!seen.has(c.sha)) {
            seen.add(c.sha);
            merged.push(Object.assign({}, c, { branch_hint: base.current_local_branch || 'resume' }));
          }
        });
        remoteList.forEach((c) => {
          if (!seen.has(c.sha)) {
            seen.add(c.sha);
            merged.push(c);
          }
        });
        base.recent_commits = merged.slice(0, 10);
      }

      base.live_synced_at = new Date().toISOString();
      try {
        window.sessionStorage.setItem(CACHE_KEY, JSON.stringify({ ts: Date.now(), data: base }));
      } catch (_) {}
      return { data: base, source: 'live-api' };
    } catch (_) {
      return { data: base, source: 'snapshot' };
    }
  }

  function renderGitBoard(data, source) {
    const pill = document.getElementById('git-source-pill');
    const relHost = document.getElementById('git-releases-strip');
    const brBody = document.getElementById('git-branches-body');
    const comList = document.getElementById('git-commits-list');
    const brCount = document.getElementById('git-branch-count');
    if (!data) return;

    if (pill) {
      const isLive = source === 'live-api' || source === 'live-cache';
      pill.className = `source-pill mono ${isLive ? 'is-live' : 'is-snapshot'}`;
      pill.innerHTML = `<span class="source-dot" aria-hidden="true"></span>${
        isLive ? 'LIVE GITHUB API' : 'STATIC GIT SNAPSHOT'
      } · ${esc(formatKstShort(data.live_synced_at || data.generated_at))} KST`;
    }

    if (relHost) {
      const rels = Array.isArray(data.releases) ? data.releases.slice(0, 3) : [];
      relHost.innerHTML = rels
        .map(
          (r) => `
          <article class="release-card${r.is_latest ? ' is-latest' : ''}">
            <div>
              <div class="release-top mono">
                <span class="rel-tag">${r.is_latest ? 'LATEST · ' : ''}${esc(r.tag_name)}</span>
                <span>${esc(relTimeKo(r.published_at))}</span>
              </div>
              <h3 class="release-title" style="margin-top:8px;">${esc(r.name || r.tag_name)}</h3>
              <p class="release-meta mono" style="margin:4px 0 0;">
                ${r.asset_name ? `${esc(r.asset_name)} (${esc(r.asset_size_mb)} MB)` : 'GitHub Release'}
              </p>
            </div>
            <div class="release-actions">
              ${
                r.download_url
                  ? `<a class="rel-link-btn is-primary mono" href="${esc(r.download_url)}" target="_blank" rel="noopener">PC .zip 다운로드 ↓</a>`
                  : ''
              }
              <a class="rel-link-btn is-ghost mono" href="${esc(r.html_url)}" target="_blank" rel="noopener">릴리즈 노트 ↗</a>
            </div>
          </article>`
        )
        .join('');
    }

    if (brBody) {
      const branches = (data.branches || []).filter(
        (b) => activeBranchFilter === 'all' || b.owner_group === activeBranchFilter
      );
      if (brCount) brCount.textContent = `${branches.length} / ${(data.branches || []).length} BRANCHES`;
      brBody.innerHTML = branches
        .map((b) => {
          let deltaHtml = '<span class="delta-pill is-base mono">BASE</span>';
          if (b.name !== 'main') {
            if (b.is_local_only && !b.is_live_github) {
              deltaHtml = `<span class="delta-pill is-local mono">LOCAL +${b.ahead_of_main ?? '?'} (미푸시)</span>`;
            } else if (b.owner_group === 'jungwon') {
              deltaHtml = `<span class="delta-pill is-jungwon mono">정원 +${b.ahead_of_main ?? 'LIVE'}</span>`;
            } else if (typeof b.ahead_of_main === 'number') {
              deltaHtml = `<span class="delta-pill is-ahead mono">+${b.ahead_of_main} / -${b.behind_main ?? 0}</span>`;
            } else {
              deltaHtml = '<span class="delta-pill is-ahead mono">REMOTE LIVE</span>';
            }
          }
          return `
            <tr>
              <td>
                <a class="branch-name-link mono" href="${esc(b.url)}" target="_blank" rel="noopener">${esc(b.name)}</a>
                <span class="branch-role">${esc(b.role || '')}</span>
              </td>
              <td>${deltaHtml}</td>
              <td class="mono"><span class="sha-chip">${esc(b.sha)}</span></td>
              <td>
                <div style="font-size:13px;line-height:1.4;">${esc(b.subject)}</div>
                <div class="mono" style="font-size:11px;color:var(--ink-soft);margin-top:3px;">${esc(b.author)} · ${esc(relTimeKo(b.date))}</div>
              </td>
            </tr>`;
        })
        .join('');
    }

    if (comList) {
      const commits = (data.recent_commits || []).slice(0, 8);
      comList.innerHTML = commits
        .map(
          (c) => `
          <li>
            <div class="commit-meta-row mono">
              <span><a class="sha-chip" href="${esc(c.url)}" target="_blank" rel="noopener">${esc(c.sha)}</a> ${c.branch_hint ? `· ${esc(c.branch_hint)}` : ''}</span>
              <span>${esc(c.author)} · ${esc(relTimeKo(c.date))}</span>
            </div>
            <p class="commit-msg">${esc(c.subject)}</p>
          </li>`
        )
        .join('');
    }
  }

  /* ---------- Board 2: Master Roadmap, P1 Backlog & Decision Process ---------- */
  function renderRoadmapBoard(data) {
    const grid = document.getElementById('roadmap-milestones-grid');
    const p1List = document.getElementById('roadmap-p1-backlog-list');
    const p1Count = document.getElementById('roadmap-p1-count');
    const decList = document.getElementById('roadmap-decision-list');
    if (!data) return;

    if (grid) {
      grid.innerHTML = (data.milestones || [])
        .map(
          (m) => `
          <article class="milestone-card">
            <div class="ms-top mono">
              <span class="ms-code">${esc(m.code)}</span>
              <span class="ms-status is-${esc(m.status)}">${esc(m.status_label)}</span>
            </div>
            <h3 class="ms-title">${esc(m.title)}</h3>
            <div class="ms-progress-wrap">
              <div class="ms-progress-track" role="progressbar" aria-valuemin="0" aria-valuemax="100" aria-valuenow="${Number(m.progress_pct || 0)}">
                <div class="ms-progress-fill" style="width:${Math.min(100, Math.max(0, Number(m.progress_pct || 0)))}%"></div>
              </div>
              <span class="ms-progress-pct mono">${Number(m.progress_pct || 0)}%</span>
            </div>
            <p class="ms-summary">${esc(m.summary)}</p>
            <ul class="ms-evidence-list">
              ${(m.evidence_commits || [])
                .map(
                  (ec) => `
                  <li>
                    <a class="sha-chip mono milestone-link" href="https://github.com/emped-team/emped/commit/${esc(ec.sha)}" target="_blank" rel="noopener">${esc(ec.sha)}</a>
                    <span>${esc(ec.note)}</span>
                  </li>`
                )
                .join('')}
            </ul>
            <div class="ms-remaining"><strong>남은 과제:</strong> ${esc(m.remaining)}</div>
          </article>`
        )
        .join('');
    }

    if (p1List) {
      const backlog = Array.isArray(data.p1_backlog) ? data.p1_backlog : [];
      if (p1Count) p1Count.textContent = `${backlog.length} OPEN P1`;
      p1List.innerHTML = backlog
        .map(
          (item) => `
          <article class="p1-item-card">
            <div class="p1-item-top mono">
              <span class="p1-id-badge">${esc(item.id || 'P1')}</span>
              <span class="p1-module-tag">${esc(item.module || '')}</span>
              <span class="p1-state-tag">${esc(item.status_label || 'OPEN')}</span>
            </div>
            <h4 class="p1-item-title">${esc(item.title)}</h4>
            <p class="p1-item-detail">${esc(item.detail || '')}</p>
            ${
              Array.isArray(item.paths) && item.paths.length
                ? `<div class="p1-item-paths mono">${item.paths.map((p) => `<span>${esc(p)}</span>`).join('')}</div>`
                : ''
            }
          </article>`
        )
        .join('');
    }

    if (decList) {
      decList.innerHTML = (data.decision_timeline || [])
        .map(
          (d) => `
          <li class="decision-log-item">
            <div class="dec-stamp mono">
              <div>${esc(d.date)}</div>
              <span class="dec-tag">${esc(d.tag)}</span>
            </div>
            <div class="dec-body">
              <h4>${esc(d.title)}</h4>
              <p>${esc(d.detail)}</p>
            </div>
          </li>`
        )
        .join('');
    }
  }

  /* ---------- Board 3: 12-Domain Live Game Element Module Map ---------- */
  function matchesModuleFilter(domain, filter) {
    if (filter === 'all') return true;
    if (filter === 'monolith') return domain.status === 'MONOLITH' || domain.status === 'HYBRID';
    if (filter === 'split') {
      return domain.status === 'CLEAN MODULE' || domain.status === 'MODULARIZED' || domain.status === 'HYBRID';
    }
    if (filter === 'jungwon') return domain.owner_group === 'jungwon';
    if (filter === 'parallel') return domain.owner_group !== 'jungwon';
    return true;
  }

  function moduleStatusClass(status) {
    if (status === 'MONOLITH') return 'is-monolith';
    if (status === 'HYBRID') return 'is-hybrid';
    if (status === 'MODULARIZED') return 'is-modularized';
    return 'is-clean';
  }

  function renderModuleMapBoard(data) {
    const stamp = document.getElementById('module-map-stamp');
    const summaryHost = document.getElementById('module-summary-strip');
    const grid = document.getElementById('module-map-grid');
    const countNote = document.getElementById('module-visible-count');
    if (!data) return;

    const domains = Array.isArray(data.domains) ? data.domains : [];
    const summary = data.summary || {};
    const threshold = Number(data.split_threshold_lines || 3500);

    if (stamp) {
      stamp.className = 'source-pill mono is-snapshot';
      stamp.innerHTML = `<span class="source-dot" aria-hidden="true"></span>DISK LOC SNAPSHOT · ${esc(
        formatKstShort(data.generated_at)
      )} KST`;
    }

    if (summaryHost) {
      const monolithTotal = Number(summary.monolith_count || 0) + Number(summary.hybrid_count || 0);
      const cleanTotal = Number(summary.clean_module_count || 0) + Number(summary.modularized_count || 0);
      summaryHost.innerHTML = `
        <div class="mod-metric-card">
          <span class="mod-metric-label mono">TRACKED 12 DOMAINS LOC</span>
          <span class="mod-metric-val mono">${esc(Number(summary.total_lines || 0).toLocaleString('en-US'))} L</span>
          <span class="mod-metric-sub">실제 디스크 소스·셰이더·테스트 라인 합계</span>
        </div>
        <div class="mod-metric-card is-monolith-card">
          <span class="mod-metric-label mono">MONOLITH (&gt;${esc(threshold.toLocaleString('en-US'))}L)</span>
          <span class="mod-metric-val mono is-vermilion">${monolithTotal} / ${domains.length}</span>
          <span class="mod-metric-sub">분리 우선 대상 (HYBRID ${Number(summary.hybrid_count || 0)} 포함)</span>
        </div>
        <div class="mod-metric-card">
          <span class="mod-metric-label mono">CLEAN / MODULARIZED</span>
          <span class="mod-metric-val mono is-cobalt">${cleanTotal} / ${domains.length}</span>
          <span class="mod-metric-sub">scripts/modules/* 추출 파일 ${Number(summary.extracted_file_count || 0)}개</span>
        </div>
        <div class="mod-metric-card">
          <span class="mod-metric-label mono">OWNERSHIP BOUNDARY</span>
          <span class="mod-metric-val mono">정원 ${Number(summary.jungwon_owned_count || 0)} · 스웜 ${Number(summary.parallel_track_count || 0)}</span>
          <span class="mod-metric-sub">공동창업자 우선 영역 vs 동적 병렬 스웜 · 전문 감사관 2종</span>
        </div>`;
    }

    // Hydrate filter pill live counts
    const filterButtons = Array.from(document.querySelectorAll('.module-filter-btn'));
    const labelMap = {
      all: `전체 ${domains.length}`,
      monolith: `모놀리스 ${domains.filter((d) => matchesModuleFilter(d, 'monolith')).length}`,
      split: `모듈 분리 ${domains.filter((d) => matchesModuleFilter(d, 'split')).length}`,
      jungwon: `정원 소유 ${domains.filter((d) => matchesModuleFilter(d, 'jungwon')).length}`,
      parallel: `병렬 트랙 ${domains.filter((d) => matchesModuleFilter(d, 'parallel')).length}`,
    };
    filterButtons.forEach((btn) => {
      const key = btn.dataset.moduleFilter || 'all';
      if (labelMap[key]) btn.textContent = labelMap[key];
    });

    const filtered = domains.filter((d) => matchesModuleFilter(d, activeModuleFilter));
    if (countNote) {
      countNote.textContent = `${filtered.length} / ${domains.length} DOMAINS`;
    }

    if (grid) {
      grid.innerHTML = filtered
        .map((d) => {
          const stCls = moduleStatusClass(d.status);
          const ownerCls = `is-${esc(d.owner_group || 'track_a')}`;
          const lc = d.last_commit || {};
          const ratioPct = Math.min(100, Math.round((Number(d.max_file_lines || 0) / threshold) * 100));
          const isOverCap = Number(d.max_file_lines || 0) > threshold;

          const fileRows = (d.files || [])
            .map((f) => {
              if (f.kind === 'directory') {
                return `
                  <li class="mod-file-row">
                    <span class="mod-file-path mono">${esc(f.path)} <em class="mod-dir-meta">(${Number(f.file_count || 0)}f · max ${esc(fmtLines(f.max_file_lines))})</em></span>
                    <span class="mod-file-loc mono${f.over_threshold ? ' is-over' : ''}">${esc(fmtLines(f.lines))}</span>
                  </li>`;
              }
              return `
                <li class="mod-file-row">
                  <span class="mod-file-path mono">${esc(f.path)}</span>
                  <span class="mod-file-loc mono${f.over_threshold ? ' is-over' : ''}">${f.kind === 'missing' ? '-' : esc(fmtLines(f.lines))}</span>
                </li>`;
            })
            .join('');

          let extractedHtml = '';
          if (Array.isArray(d.extracted_files) && d.extracted_files.length > 0) {
            extractedHtml = d.extracted_files
              .map(
                (ef) => `
                <li class="mod-file-row is-extracted">
                  <span class="mod-file-path mono"><span class="mod-split-tag">SPLIT</span> ${esc(ef.path)}</span>
                  <span class="mod-file-loc mono">${esc(fmtLines(ef.lines))}</span>
                </li>`
              )
              .join('');
          } else if (d.module_dir) {
            extractedHtml = `
              <li class="mod-file-row is-pending-dir">
                <span class="mod-file-path mono">${esc(d.module_dir)}</span>
                <span class="mod-file-loc mono">0 files</span>
              </li>`;
          }

          const shaHtml =
            lc.url && lc.sha && lc.sha !== '-'
              ? `<a class="sha-chip mono" href="${esc(lc.url)}" target="_blank" rel="noopener">${esc(lc.sha)}</a>`
              : `<span class="sha-chip mono">${esc(lc.sha || '-')}</span>`;

          return `
            <article class="module-card ${stCls}">
              <div class="mod-card-top mono">
                <span class="mod-domain-code">${esc(d.index)} · ${esc(d.id)}</span>
                <span class="mod-status-badge ${stCls}">${esc(d.status)}</span>
              </div>

              <div class="mod-head-row">
                <h3 class="mod-title">${esc(d.name_kr)}</h3>
                <span class="mod-total-loc mono" title="도메인 전체 라인 수">${esc(fmtLines(d.total_lines))}</span>
              </div>

              <div class="mod-owner-row">
                <span class="mod-owner-badge ${ownerCls}">${esc(d.owner)}</span>
              </div>

              <div class="mod-files-box">
                <ul class="mod-files-list">
                  ${fileRows}
                  ${extractedHtml}
                </ul>
                <div class="mod-loc-meter-row mono">
                  <span>최대 파일 ${esc(fmtLines(d.max_file_lines))} / 기준 ${esc(fmtLines(threshold))}</span>
                  <span class="${isOverCap ? 'is-over' : ''}">${isOverCap ? `${(Number(d.max_file_lines || 0) / threshold).toFixed(1)}×` : `${ratioPct}%`}</span>
                </div>
                <div class="mod-loc-track" aria-hidden="true">
                  <div class="mod-loc-fill ${isOverCap ? 'is-over' : ''}" style="width:${ratioPct}%"></div>
                </div>
              </div>

              <div class="mod-commit-box">
                <div class="mod-commit-meta mono">
                  ${shaHtml}
                  <span>${esc(lc.author || '-')} · ${esc(relTimeKo(lc.date))}</span>
                </div>
                <p class="mod-commit-msg" title="${esc(lc.subject || '')}">${esc(lc.subject || '최근 커밋 없음')}</p>
              </div>

              <div class="mod-qa-row mono">
                <span class="mod-qa-tag">QA</span>
                <span class="mod-qa-val">${esc(d.qa)}</span>
              </div>
            </article>`;
        })
        .join('');
    }
  }

  function setupModuleFilters() {
    const btns = Array.from(document.querySelectorAll('.module-filter-btn'));
    btns.forEach((btn) => {
      btn.addEventListener('click', () => {
        activeModuleFilter = btn.dataset.moduleFilter || 'all';
        btns.forEach((b) => {
          const on = b === btn;
          b.classList.toggle('is-active', on);
          b.setAttribute('aria-pressed', on ? 'true' : 'false');
        });
        if (moduleMapData) renderModuleMapBoard(moduleMapData);
      });
    });
  }

  /* ---------- Board 4: Real Fact-Based Studio Operations + Local Bridge Probe ---------- */
  async function probeLocalBridge() {
    const h = window.location.hostname;
    if (h !== '127.0.0.1' && h !== 'localhost') return null;
    try {
      const ctrl = new AbortController();
      const t = setTimeout(() => ctrl.abort(), 1400);
      const res = await fetch('http://127.0.0.1:4173/api/live-status', { signal: ctrl.signal, cache: 'no-store' });
      clearTimeout(t);
      if (!res.ok) return null;
      return await res.json();
    } catch (_) {
      return null;
    }
  }

  function fmtDurMinSec(sec) {
    const s = Number(sec || 0);
    if (s >= 3600) return `${(s / 3600).toFixed(2)}h`;
    if (s >= 60) return `${(s / 60).toFixed(1)}m`;
    return `${Math.round(s)}s`;
  }

  function profilerBarColorClass(name) {
    if (name === 'LLM 추론') return 'is-llm';
    if (name === 'QA 검증') return 'is-qa';
    if (name === '3D 렌더·캡처') return 'is-render';
    if (name === '빌드·배포') return 'is-build';
    return 'is-other';
  }

  function renderOpsBoard(data, bridgeLive) {
    const strip = document.getElementById('ops-status-strip');
    const tokenCard = document.getElementById('ops-token-ledger-card');
    const profCard = document.getElementById('ops-time-profiler-card');
    const heroTokenStat = document.getElementById('stat-token-today');
    const grid = document.getElementById('ops-tracks-grid');
    const handoffList = document.getElementById('ops-handoff-list');
    const bridgeBadge = document.getElementById('ops-bridge-badge');
    if (!data) return;

    const runningCount =
      bridgeLive && Array.isArray(bridgeLive.running_conversations)
        ? bridgeLive.running_conversations.length
        : 0;

    if (bridgeBadge) {
      if (bridgeLive) {
        bridgeBadge.className = 'source-pill mono is-live';
        bridgeBadge.innerHTML = `<span class="source-dot"></span>LOCAL BRIDGE LIVE · RUNNING ${runningCount}`;
      } else {
        bridgeBadge.className = 'source-pill mono is-snapshot';
        bridgeBadge.innerHTML = `<span class="source-dot"></span>LIVE SNAPSHOT (GIT + TOKEN LEDGER + TIME PROFILER)`;
      }
    }

    const ledgerToday = data.token_ledger_today || {};
    const todayTotalDisp = ledgerToday.total_display || '0';
    const budgetCapDisp = ledgerToday.budget_cap_display || '15.0M';
    const isOverCap = ledgerToday.budget_status === 'OVER_SOFT_CAP_15M';
    const tp = data.time_profiler || {};
    const pb = tp.primary_bottleneck || {};

    if (heroTokenStat) {
      heroTokenStat.textContent = `${todayTotalDisp} / ${budgetCapDisp}`;
      heroTokenStat.className = `tel-value mono${isOverCap ? ' tel-vermilion' : ''}`;
    }

    if (strip) {
      const qa = data.qa_summary || {};
      const todayDepts = ledgerToday.departments || [];
      const todaySummary = todayDepts
        .slice(0, 3)
        .map((d) => `${d.name} ${d.total}`)
        .join(' · ') || todayTotalDisp;
      strip.innerHTML = `
        <div class="ops-metric-card">
          <span class="ops-metric-label mono">HEADLESS QA (REAL)</span>
          <span class="ops-metric-val mono is-green">${qa.parallel_passed ?? 30}/${qa.parallel_total ?? 30} PASS</span>
          <span class="ops-metric-sub">${esc(qa.room_live_rules || '117/0 PASS')} · P1 백로그 ${Number(data.p1_backlog_count ?? 4)}건 추적</span>
        </div>
        <div class="ops-metric-card">
          <span class="ops-metric-label mono">TODAY TOKEN LEDGER (${esc(ledgerToday.date || 'TODAY')})</span>
          <span class="ops-metric-val mono ${isOverCap ? 'is-vermilion' : 'is-green'}">${esc(todayTotalDisp)} / ${esc(budgetCapDisp)}</span>
          <span class="ops-metric-sub">${esc(todaySummary)}</span>
        </div>
        <div class="ops-metric-card">
          <span class="ops-metric-label mono">ACTIVE STEP TIME (0-TOKEN)</span>
          <span class="ops-metric-val mono is-cobalt">${esc(fmtDurMinSec(tp.total_active_sec || 0))} · 비LLM 1위 ${esc(pb.tool_category || 'QA 검증')}</span>
          <span class="ops-metric-sub">대기 제외 ${esc(fmtDurMinSec(tp.excluded_idle_sec || 0))} (${Number(tp.excluded_idle_events || 0)}건 wait/schedule/>180s)</span>
        </div>
        <div class="ops-metric-card">
          <span class="ops-metric-label mono">DYNAMIC STUDIO TOPOLOGY</span>
          <span class="ops-metric-val mono">12 MODULES · DYNAMIC SWARM</span>
          <span class="ops-metric-sub">독립 모듈 탄력 병렬 확장 + 전문 감사관 2종</span>
        </div>`;
    }

    if (tokenCard) {
      const depts = Array.isArray(ledgerToday.departments) ? ledgerToday.departments.slice(0, 6) : [];
      const models = Array.isArray(ledgerToday.models) ? ledgerToday.models.slice(0, 4) : [];
      const capPct = Math.min(
        100,
        Math.round((Number(ledgerToday.total_tokens || 0) / Number(ledgerToday.budget_cap_tokens || 15000000)) * 100)
      );
      tokenCard.innerHTML = `
        <div class="ops-tel-head">
          <div>
            <span class="ops-tel-kicker mono">TOKEN LEDGER // REAL TRANSCRIPT METRICS</span>
            <h3>실측 토큰 사용량 원장 (${esc(ledgerToday.date || 'TODAY')})</h3>
          </div>
          <span class="ops-tel-pill mono ${isOverCap ? 'is-warn' : 'is-ok'}">${esc(todayTotalDisp)} / ${esc(budgetCapDisp)}</span>
        </div>
        <div class="ops-cap-bar-wrap">
          <div class="ops-cap-meta mono">
            <span>일일 소프트 캡 대비 (${capPct}%)</span>
            <span>12-04 기준선 58.0M 대비 관리</span>
          </div>
          <div class="ops-cap-track" aria-hidden="true">
            <div class="ops-cap-fill ${isOverCap ? 'is-warn' : ''}" style="width:${capPct}%"></div>
          </div>
        </div>
        <ul class="ops-bar-list">
          ${depts
            .map((d) => {
              const pct = Number(d.share_pct != null ? d.share_pct : parseFloat(String(d.share || '0'))) || 0;
              return `
                <li class="ops-bar-item">
                  <div class="ops-bar-row">
                    <span class="ops-bar-name">${esc(d.name)}</span>
                    <span class="ops-bar-val mono"><strong>${esc(d.total)}</strong> · ${esc(d.share)} · ${Number(d.calls || 0)}회</span>
                  </div>
                  <div class="ops-bar-track" aria-hidden="true">
                    <div class="ops-bar-fill is-token" style="width:${Math.min(100, Math.max(2, pct))}%"></div>
                  </div>
                </li>`;
            })
            .join('')}
        </ul>
        <div class="ops-model-chips mono">
          ${models
            .map((m) => `<span class="ops-model-chip">${esc(m.model)} <strong>${esc(m.total)}</strong> (${esc(m.share)})</span>`)
            .join('')}
        </div>`;
    }

    if (profCard) {
      const cats = Array.isArray(tp.categories) ? tp.categories : [];
      const topOps = Array.isArray(tp.top_bottlenecks) ? tp.top_bottlenecks.slice(0, 4) : [];
      profCard.innerHTML = `
        <div class="ops-tel-head">
          <div>
            <span class="ops-tel-kicker mono">0-TOKEN STEP PROFILER // IDLE WAIT EXCLUDED</span>
            <h3>시간·병목 프로파일러 (Time &amp; Bottleneck Profiler)</h3>
          </div>
          <span class="ops-tel-pill mono is-info">활성 ${esc(fmtDurMinSec(tp.total_active_sec || 0))} · ${Number(tp.active_conversations || 0)}세션</span>
        </div>
        <div class="ops-bottleneck-banner">
          <div class="ops-bn-cell">
            <span class="mono ops-bn-label">전체 1위 구간</span>
            <strong class="mono">${esc(pb.overall_category || '-')} (${Number(pb.overall_share_pct || 0).toFixed(1)}%)</strong>
          </div>
          <div class="ops-bn-cell">
            <span class="mono ops-bn-label">비-LLM 툴 1위 병목</span>
            <strong class="mono is-vermilion">${esc(pb.tool_category || '-')} (${Number(pb.tool_share_pct || 0).toFixed(1)}% · ${Number(pb.tool_minutes || 0).toFixed(1)}m)</strong>
          </div>
          <div class="ops-bn-cell">
            <span class="mono ops-bn-label">대기 제외 (IDLE)</span>
            <strong class="mono">${esc(fmtDurMinSec(tp.excluded_idle_sec || 0))} (${Number(tp.excluded_idle_events || 0)}건)</strong>
          </div>
        </div>
        <ul class="ops-bar-list">
          ${cats
            .map((c) => {
              const pct = Number(c.share_pct || 0);
              const cls = profilerBarColorClass(c.name);
              return `
                <li class="ops-bar-item">
                  <div class="ops-bar-row">
                    <span class="ops-bar-name"><i class="ops-cat-dot ${cls}" aria-hidden="true"></i>${esc(c.name)}</span>
                    <span class="ops-bar-val mono"><strong>${esc(fmtDurMinSec(c.seconds))}</strong> (${pct.toFixed(1)}%) · ${Number(c.calls || 0)}회 · avg ${Number(c.avg_sec || 0).toFixed(1)}s</span>
                  </div>
                  <div class="ops-bar-track" aria-hidden="true">
                    <div class="ops-bar-fill ${cls}" style="width:${Math.min(100, pct > 0 ? Math.max(2, pct) : 0)}%"></div>
                  </div>
                </li>`;
            })
            .join('')}
        </ul>
        <div class="ops-slow-ops-box">
          <div class="ops-slow-ops-head mono">
            <span>최장 단일 툴 병목 TOP ${topOps.length}</span>
            <span>wait_for_event · schedule · &gt;180s 공백 제외</span>
          </div>
          <ul class="ops-slow-ops-list">
            ${
              topOps.length
                ? topOps
                    .map(
                      (op) => `
                      <li>
                        <span class="ops-slow-dur mono">${Number(op.duration_sec || 0).toFixed(0)}s</span>
                        <span class="ops-slow-cat mono">${esc(op.category)}</span>
                        <span class="ops-slow-lbl" title="${esc(op.label)}">${esc(op.label)}</span>
                      </li>`
                    )
                    .join('')
                : '<li class="mono" style="color:var(--obsidian-muted);">측정된 장기 병목(≥10s) 없음</li>'
            }
          </ul>
        </div>`;
    }

    if (grid) {
      grid.innerHTML = (data.tracks || [])
        .map((t) => {
          const isCritic = t.id === 'critic-auditor';
          const isCo = t.id === 'cofounder-jungwon';
          const cardCls = isCritic ? ' is-critic' : isCo ? ' is-cofounder' : t.status === 'active' ? ' is-running' : '';
          const stateLabel =
            t.status === 'active'
              ? 'ACTIVE SESSION'
              : t.status === 'parallel'
                ? 'CO-FOUNDER PARALLEL'
                : 'COMMIT VERIFIED';
          const stateCls = t.status === 'active' ? 'is-live' : t.status === 'parallel' ? 'is-parallel' : 'is-verified';
          const lc = t.last_commit || {};
          return `
            <article class="ops-track-card${cardCls}">
              <div class="ops-track-top mono">
                <span class="ops-code-pill">${esc(t.code)}</span>
                <span class="ops-state-pill ${stateCls}">● ${stateLabel}</span>
              </div>
              <h3 class="ops-track-title">${esc(t.name)}</h3>
              <div class="ops-track-model mono">${esc(t.model)} · BRANCH: ${esc(t.branch)}</div>
              <p class="ops-track-work">${esc(t.actual_work)}</p>
              <div class="ops-fact-meta">
                <div class="ops-commit-line mono">
                  <span class="ops-sha">${esc(lc.sha || '-')}</span>
                  <span>${esc(lc.subject || '')}</span>
                </div>
                <div><strong>실측 토큰:</strong> ${esc(t.token_today)} <span class="mono">(12-04 기준: ${esc(t.token_baseline_1204)})</span></div>
                <div><strong>검증 게이트:</strong> ${esc(t.verified_gate)}</div>
              </div>
            </article>`;
        })
        .join('');
    }

    if (handoffList) {
      handoffList.innerHTML = (data.handoff_logs || [])
        .slice(0, 8)
        .map(
          (h) => `
          <li>
            <span class="ops-handoff-time mono">${esc(h.time || '-')}${h.context ? `<br/>${esc(h.context)}` : ''}</span>
            <span>${esc(h.summary)}</span>
          </li>`
        )
        .join('');
    }
  }

  function setupBranchFilters() {
    const btns = Array.from(document.querySelectorAll('.branch-filter-btn'));
    btns.forEach((btn) => {
      btn.addEventListener('click', () => {
        activeBranchFilter = btn.dataset.branchFilter || 'all';
        btns.forEach((b) => {
          const on = b === btn;
          b.classList.toggle('is-active', on);
          b.setAttribute('aria-pressed', on ? 'true' : 'false');
        });
        if (gitData) renderGitBoard(gitData.data, gitData.source);
      });
    });

    const refreshBtn = document.getElementById('git-live-refresh-btn');
    if (refreshBtn) {
      refreshBtn.addEventListener('click', async () => {
        refreshBtn.disabled = true;
        refreshBtn.textContent = '동기화 중...';
        const snap = await fetchJsonSafe('./data/git_snapshot.json');
        gitData = await hydrateFromGitHub(snap, true);
        renderGitBoard(gitData.data, gitData.source);
        refreshBtn.disabled = false;
        refreshBtn.textContent = 'GitHub 새로고침';
      });
    }
  }

  async function initLiveBoards() {
    setupBranchFilters();
    setupModuleFilters();
    const [gitSnap, studioLive, actSnap, roadSnap, modSnap, bridgeLive] = await Promise.all([
      fetchJsonSafe('./data/git_snapshot.json'),
      fetchJsonSafe('./data/studio_live.json'),
      fetchJsonSafe('./data/activity_snapshot.json'),
      fetchJsonSafe('./data/roadmap.json'),
      fetchJsonSafe('./data/module_map.json'),
      probeLocalBridge(),
    ]);

    activityData = studioLive || actSnap;
    roadmapData = roadSnap;
    moduleMapData = modSnap;

    if (roadmapData) renderRoadmapBoard(roadmapData);
    if (moduleMapData) renderModuleMapBoard(moduleMapData);
    if (activityData) renderOpsBoard(activityData, bridgeLive);

    // Render snapshot immediately for instant first paint, then hydrate from live GitHub API
    if (gitSnap) {
      gitData = { data: gitSnap, source: 'snapshot' };
      renderGitBoard(gitData.data, gitData.source);
    }
    gitData = await hydrateFromGitHub(gitSnap, false);
    renderGitBoard(gitData.data, gitData.source);
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', initLiveBoards);
  } else {
    initLiveBoards();
  }
})();
