(() => {
  'use strict';

  const SVG_NS = 'http://www.w3.org/2000/svg';
  const PAGE =
    (document.body && document.body.dataset && document.body.dataset.studioPage) || 'org';
  const ROOT_PREFIX = '../../';

  const DATA_URLS = {
    studioLive: `${ROOT_PREFIX}data/studio_live.json`,
    gitSnapshot: `${ROOT_PREFIX}data/git_snapshot.json`,
    moduleMap: `${ROOT_PREFIX}data/module_map.json`,
    roadmap: `${ROOT_PREFIX}data/roadmap.json`,
    deliveries: `${ROOT_PREFIX}data/deliveries.json`,
    sfxAudition: `${ROOT_PREFIX}data/sfx_audition.json`,
    reelsShowcase: `${ROOT_PREFIX}data/reels_showcase.json`
  };

  const IDEA_API_DEFAULT = 'https://emped-relay.onrender.com';
  const IDEAS_STORAGE_KEY = 'bioforge_studio_ideas_v1';
  const AUTHOR_STORAGE_KEY = 'bioforge_studio_idea_author_v1';

  /* ---------- Utilities ---------- */

  function el(tag, attrs = {}, text = null) {
    const node = document.createElement(tag);
    Object.entries(attrs).forEach(([k, v]) => {
      if (v === null || v === undefined) return;
      if (k === 'className') node.className = String(v);
      else node.setAttribute(k, String(v));
    });
    if (text !== null && text !== undefined) node.textContent = String(text);
    return node;
  }

  function svgEl(tag, attrs = {}, text = null) {
    const node = document.createElementNS(SVG_NS, tag);
    Object.entries(attrs).forEach(([k, v]) => {
      if (v === null || v === undefined) return;
      node.setAttribute(k, String(v));
    });
    if (text !== null && text !== undefined) node.textContent = String(text);
    return node;
  }

  function clearNode(node) {
    if (!node) return;
    while (node.firstChild) node.removeChild(node.firstChild);
  }

  function formatKstShort(isoStr) {
    if (!isoStr) return '';
    const ms = Date.parse(isoStr);
    if (!Number.isFinite(ms)) return String(isoStr).slice(0, 16);
    const kst = new Date(ms + 9 * 60 * 60 * 1000);
    const mm = String(kst.getUTCMonth() + 1).padStart(2, '0');
    const dd = String(kst.getUTCDate()).padStart(2, '0');
    const hh = String(kst.getUTCHours()).padStart(2, '0');
    const mi = String(kst.getUTCMinutes()).padStart(2, '0');
    return `${mm}-${dd} ${hh}:${mi}`;
  }

  function formatKstFull(isoStr) {
    if (!isoStr) return '';
    const ms = Date.parse(isoStr);
    if (!Number.isFinite(ms)) return String(isoStr).slice(0, 16);
    const kst = new Date(ms + 9 * 60 * 60 * 1000);
    const yyyy = kst.getUTCFullYear();
    const mm = String(kst.getUTCMonth() + 1).padStart(2, '0');
    const dd = String(kst.getUTCDate()).padStart(2, '0');
    const hh = String(kst.getUTCHours()).padStart(2, '0');
    const mi = String(kst.getUTCMinutes()).padStart(2, '0');
    return `${yyyy}-${mm}-${dd} ${hh}:${mi}`;
  }

  function formatLocShort(lines) {
    const n = Number(lines) || 0;
    if (n >= 1000) return `${(n / 1000).toFixed(1)}K`;
    return String(n);
  }

  function formatDurationCompact(seconds) {
    const sec = Math.max(0, Number(seconds) || 0);
    const min = sec / 60;
    if (min >= 60) return `${(min / 60).toFixed(2)}h`;
    if (min >= 1) return `${min.toFixed(1)}m`;
    return `${Math.round(sec)}s`;
  }

  function formatMinSec(seconds) {
    const total = Math.max(0, Math.round(Number(seconds) || 0));
    const m = Math.floor(total / 60);
    const s = total % 60;
    return m > 0 ? `${m}m ${String(s).padStart(2, '0')}s` : `${s}s`;
  }

  function parseTokenMillions(displayStr) {
    const raw = String(displayStr || '').trim().toUpperCase();
    const num = parseFloat(raw.replace(/[^0-9.]/g, ''));
    if (!Number.isFinite(num)) return 0;
    if (raw.endsWith('K')) return num / 1000;
    return num;
  }

  function shortVersionFromTag(tagName) {
    const m = String(tagName || '').match(/v\d+(?:\.\d+)+/i);
    return m ? m[0] : (tagName || 'v1.2.1');
  }

  function normalizeReportHref(reportPath) {
    const raw = String(reportPath || '').trim();
    if (!raw) return `${ROOT_PREFIX}reports/`;
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    if (raw.startsWith('../../')) return raw;
    if (raw.startsWith('../')) return `${ROOT_PREFIX}${raw.slice(3)}`;
    if (raw.startsWith('./')) return `${ROOT_PREFIX}${raw.slice(2)}`;
    return `${ROOT_PREFIX}${raw.replace(/^\/+/, '')}`;
  }

  function isBacklogClosedOrReview(item) {
    const st = String((item && item.status) || '').toLowerCase();
    return st === 'done' || st === 'implemented' || st === 'in_review' || st === 'completed';
  }

  async function fetchJsonSafe(url) {
    const res = await fetch(url, { cache: 'no-store' });
    if (!res.ok) throw new Error(`HTTP ${res.status} for ${url}`);
    return res.json();
  }

  /* ---------- Shared Masthead & KPIs ---------- */

  function hydrateMastheadAndKpis(studioLive, gitSnapshot, moduleMap) {
    const syncTextEl = document.getElementById('live-sync-text');
    const generated =
      (studioLive && studioLive.generated_at) ||
      (gitSnapshot && gitSnapshot.generated_at) ||
      '';
    const mainBranch =
      gitSnapshot && Array.isArray(gitSnapshot.branches)
        ? gitSnapshot.branches.find((b) => b.name === 'main')
        : null;
    const mainSha = (mainBranch && mainBranch.sha) || (gitSnapshot && gitSnapshot.head_sha) || '871e878';

    if (syncTextEl && generated) {
      syncTextEl.textContent = `SYNC ${formatKstFull(generated)} KST · main ${mainSha}`;
    }

    // KPI 1: Latest Release
    const releases = gitSnapshot && Array.isArray(gitSnapshot.releases) ? gitSnapshot.releases : [];
    const latest = releases.find((r) => r.is_latest) || releases[0];
    if (latest) {
      const ver = shortVersionFromTag(latest.tag_name);
      const sizeMb = Number(latest.asset_size_mb) || 207.2;
      const relVal = document.getElementById('kpi-release-val');
      const relDelta = document.getElementById('kpi-release-delta');
      const cta = document.getElementById('header-download-cta');
      if (relVal) relVal.textContent = ver;
      if (relDelta) {
        const baselineMb = 358;
        const pct = Math.round(((baselineMb - sizeMb) / baselineMb) * 100);
        const pctNote = pct > 0 ? ` (−${pct}%)` : '';
        relDelta.textContent = `${Math.round(sizeMb)} MB ZIP${pctNote} · Vulkan + OpenGL3 3드라이버 PASS`;
      }
      if (cta && latest.html_url) {
        cta.setAttribute('href', 'https://github.com/emped-team/emped/releases/latest');
      }
    }

    // KPI 2: QA Pass Rate
    const qa = studioLive && studioLive.qa_summary;
    if (qa) {
      const passed = Number(qa.parallel_passed) || 0;
      const total = Number(qa.parallel_total) || 1;
      const rate = Math.round((passed / total) * 100);
      const qaVal = document.getElementById('kpi-qa-val');
      const qaDelta = document.getElementById('kpi-qa-delta');
      const qaBadge = document.getElementById('kpi-qa-badge');
      if (qaVal) qaVal.textContent = `${rate}%`;
      if (qaDelta) {
        const roomLabel = String(qa.room_live_rules || '117/0 PASS').replace(/\s*PASS$/i, '');
        qaDelta.textContent = `${passed} / ${total} 자동 QA · ${roomLabel} 룸 라이브 룰`;
      }
      if (qaBadge) qaBadge.textContent = passed === total ? 'PASS' : 'CHECK';
    }

    // KPI 3: Core Delta
    const monolithCount =
      moduleMap && moduleMap.summary ? Number(moduleMap.summary.monolith_count) : 0;
    const deltaSub = document.getElementById('kpi-delta-sub');
    if (deltaSub) {
      deltaSub.textContent = `1,184→493 MB · 뚱이 스왑 −91% · 모놀리스 ${monolithCount}개`;
    }
  }

  /* ---------- Tab 2 (Org): Live GitHub Branch / Release / Deploy Flow ---------- */

  function renderFig1Pipeline(gitSnapshot, studioLive) {
    const svg = document.getElementById('fig1-svg');
    const mobileWrap = document.getElementById('fig1-mobile');
    if (!svg && !mobileWrap) return;

    const branches = gitSnapshot && Array.isArray(gitSnapshot.branches) ? gitSnapshot.branches : [];
    const commits = gitSnapshot && Array.isArray(gitSnapshot.recent_commits) ? gitSnapshot.recent_commits : [];
    const releases = gitSnapshot && Array.isArray(gitSnapshot.releases) ? gitSnapshot.releases : [];

    const mainBr = branches.find((b) => b.name === 'main');
    const v4Br = branches.find((b) => String(b.name).includes('cartoon-cel-specials-motion-v4'));
    const workBr = branches.find((b) => String(b.name).includes('antigravity/'));
    const isoBr = branches.find((b) => String(b.name).includes('test-unified-strinova-rebuild'));
    const optCommit =
      commits.find((c) => String(c.subject || '').toLowerCase().includes('vulkan')) || commits[0];
    const latestRel = releases.find((r) => r.is_latest) || releases[0];

    const mainSha = (mainBr && mainBr.sha) || (gitSnapshot && gitSnapshot.head_sha) || '871e878';
    const v4Sha = (v4Br && v4Br.sha) || '13cc38a';
    const workSha = (workBr && workBr.sha) || (optCommit && optCommit.sha) || '1de2b9a';
    const workLabel = workBr && workBr.name ? workBr.name.replace(/^origin\//, '') : 'antigravity/*';
    const shortWorkLabel = workLabel.length > 26 ? `${workLabel.slice(0, 24)}…` : workLabel;
    const isoSha = (isoBr && isoBr.sha) || 'cf96143';
    const relVer = latestRel ? shortVersionFromTag(latestRel.tag_name) : 'v1.2.1';
    const relSize = latestRel && latestRel.asset_size_mb ? `${Number(latestRel.asset_size_mb).toFixed(1)} MB` : '207.2 MB';
    const qaPassed = (studioLive && studioLive.qa_summary && studioLive.qa_summary.parallel_passed) || 30;
    const qaTotal = (studioLive && studioLive.qa_summary && studioLive.qa_summary.parallel_total) || 30;

    const metaEl = document.getElementById('fig1-meta');
    if (metaEl) {
      metaEl.textContent = `HEAD main @ ${mainSha} · ${latestRel ? latestRel.tag_name : 'v1.2.1'}`;
    }

    if (svg) {
      clearNode(svg);

      svg.appendChild(svgEl('title', { id: 'fig1-title' }, '실시간 GitHub 브랜치·릴리즈·배포 흐름도'));
      svg.appendChild(
        svgEl(
          'desc',
          { id: 'fig1-desc' },
          `정원 브랜치(${v4Sha})와 작업 브랜치(${workSha})가 main(${mainSha}) QA ${qaPassed}/${qaTotal} + 감사관 PASS 게이트를 거쳐 GitHub Release ${relVer}와 gh-pages 5탭 포털로 배포됩니다.`
        )
      );

      const defs = svgEl('defs');
      [
        ['arrow-cobalt', '#1D4ED8'],
        ['arrow-ink', '#14151A'],
        ['arrow-vermilion', '#E5392D']
      ].forEach(([id, fill]) => {
        const m = svgEl('marker', {
          id,
          viewBox: '0 0 10 10',
          refX: '8',
          refY: '5',
          markerWidth: '7',
          markerHeight: '7',
          orient: 'auto'
        });
        m.appendChild(svgEl('path', { d: 'M0 1 L8 5 L0 9 Z', fill }));
        defs.appendChild(m);
      });
      svg.appendChild(defs);

      svg.appendChild(
        svgEl('line', {
          x1: 20,
          y1: 152,
          x2: 430,
          y2: 152,
          stroke: '#DDD8CE',
          'stroke-width': 1,
          'stroke-dasharray': '3 3'
        })
      );

      // Lane 1: Jungwon Branch
      svg.appendChild(
        svgEl('rect', {
          x: 20,
          y: 14,
          width: 330,
          height: 58,
          rx: 4,
          fill: '#F0F5FF',
          stroke: '#1D4ED8',
          'stroke-width': 1.75
        })
      );
      svg.appendChild(svgEl('rect', { x: 20, y: 14, width: 5, height: 58, rx: 1, fill: '#1D4ED8' }));
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 36,
            y: 37,
            fill: '#14151A',
            'font-family': 'Pretendard Variable, sans-serif',
            'font-size': 13.5,
            'font-weight': 700
          },
          '정원 브랜치 · 충돌 제로 보호'
        )
      );
      svg.appendChild(svgEl('rect', { x: 242, y: 21, width: 96, height: 20, rx: 2, fill: '#1D4ED8' }));
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 290,
            y: 34.5,
            'text-anchor': 'middle',
            fill: '#FFFFFF',
            'font-family': 'JetBrains Mono, monospace',
            'font-size': 10.5,
            'font-weight': 700
          },
          'CO-FOUNDER'
        )
      );
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 36,
            y: 59,
            fill: '#1D4ED8',
            'font-family': 'JetBrains Mono, monospace',
            'font-size': 11
          },
          `origin/jungwon/cartoon-cel-...-v4 · ${v4Sha}`
        )
      );

      // Lane 2: Antigravity Parallel Work Branch
      svg.appendChild(
        svgEl('rect', {
          x: 20,
          y: 84,
          width: 330,
          height: 58,
          rx: 4,
          fill: '#FAF8F4',
          stroke: '#14151A',
          'stroke-width': 1.5
        })
      );
      svg.appendChild(svgEl('rect', { x: 20, y: 84, width: 5, height: 58, rx: 1, fill: '#14151A' }));
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 36,
            y: 107,
            fill: '#14151A',
            'font-family': 'Pretendard Variable, sans-serif',
            'font-size': 13.5,
            'font-weight': 700
          },
          '작업 브랜치 · 12모듈 병렬'
        )
      );
      svg.appendChild(svgEl('rect', { x: 266, y: 91, width: 72, height: 20, rx: 2, fill: '#14151A' }));
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 302,
            y: 104.5,
            'text-anchor': 'middle',
            fill: '#FAF8F4',
            'font-family': 'JetBrains Mono, monospace',
            'font-size': 10.5,
            'font-weight': 700
          },
          'SWARM'
        )
      );
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 36,
            y: 129,
            fill: '#545764',
            'font-family': 'JetBrains Mono, monospace',
            'font-size': 11.5
          },
          `${shortWorkLabel} · ${workSha}`
        )
      );

      // Lane 3: Isolated Experimental
      svg.appendChild(
        svgEl('rect', {
          x: 20,
          y: 160,
          width: 330,
          height: 56,
          rx: 4,
          fill: '#EFECE5',
          stroke: '#9B9589',
          'stroke-width': 1.5,
          'stroke-dasharray': '5 4'
        })
      );
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 34,
            y: 183,
            fill: '#545764',
            'font-family': 'JetBrains Mono, monospace',
            'font-size': 12,
            'font-weight': 600
          },
          'test-unified-strinova-rebuild'
        )
      );
      svg.appendChild(
        svgEl('rect', {
          x: 258,
          y: 168,
          width: 80,
          height: 20,
          rx: 2,
          fill: '#FAF8F4',
          stroke: '#9B9589',
          'stroke-width': 1
        })
      );
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 298,
            y: 181.5,
            'text-anchor': 'middle',
            fill: '#545764',
            'font-family': 'Pretendard Variable, sans-serif',
            'font-size': 10.5,
            'font-weight': 700
          },
          '미병합 격리'
        )
      );
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 34,
            y: 203,
            fill: '#545764',
            'font-family': 'JetBrains Mono, monospace',
            'font-size': 11
          },
          `${isoSha} · main 미유입 (실험 브랜치 격리)`
        )
      );

      // Connectors Left -> Center
      svg.appendChild(
        svgEl('path', {
          d: 'M350 43 H408 V80 H456',
          fill: 'none',
          stroke: '#1D4ED8',
          'stroke-width': 2,
          'marker-end': 'url(#arrow-cobalt)'
        })
      );
      svg.appendChild(
        svgEl('rect', {
          x: 376,
          y: 33,
          width: 46,
          height: 19,
          rx: 2,
          fill: '#FAF8F4',
          stroke: '#1D4ED8',
          'stroke-width': 1
        })
      );
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 399,
            y: 46,
            'text-anchor': 'middle',
            fill: '#1D4ED8',
            'font-family': 'Pretendard Variable, sans-serif',
            'font-size': 11,
            'font-weight': 700
          },
          '병합'
        )
      );

      svg.appendChild(
        svgEl('path', {
          d: 'M350 113 H408 V108 H456',
          fill: 'none',
          stroke: '#14151A',
          'stroke-width': 2,
          'marker-end': 'url(#arrow-ink)'
        })
      );
      svg.appendChild(
        svgEl('rect', {
          x: 376,
          y: 103,
          width: 46,
          height: 19,
          rx: 2,
          fill: '#FAF8F4',
          stroke: '#14151A',
          'stroke-width': 1
        })
      );
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 399,
            y: 116,
            'text-anchor': 'middle',
            fill: '#14151A',
            'font-family': 'Pretendard Variable, sans-serif',
            'font-size': 11,
            'font-weight': 700
          },
          '병합'
        )
      );

      svg.appendChild(
        svgEl('line', {
          x1: 350,
          y1: 188,
          x2: 384,
          y2: 188,
          stroke: '#9B9589',
          'stroke-width': 1.5,
          'stroke-dasharray': '4 3'
        })
      );
      svg.appendChild(svgEl('line', { x1: 384, y1: 177, x2: 384, y2: 199, stroke: '#9B9589', 'stroke-width': 2 }));
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 394,
            y: 192,
            fill: '#545764',
            'font-family': 'Pretendard Variable, sans-serif',
            'font-size': 11.5,
            'font-weight': 600
          },
          '격리 유지'
        )
      );

      // Center Node: main QA Gate
      svg.appendChild(
        svgEl('rect', {
          x: 462,
          y: 38,
          width: 240,
          height: 110,
          rx: 4,
          fill: '#FAF8F4',
          stroke: '#16A34A',
          'stroke-width': 2
        })
      );
      svg.appendChild(svgEl('rect', { x: 463, y: 39, width: 238, height: 26, rx: 2, fill: '#EDF9F0' }));
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 582,
            y: 56,
            'text-anchor': 'middle',
            fill: '#15803D',
            'font-family': 'JetBrains Mono, monospace',
            'font-size': 11,
            'font-weight': 700
          },
          'STABLE MAIN · QA GATE'
        )
      );
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 480,
            y: 96,
            fill: '#14151A',
            'font-family': 'Space Grotesk, sans-serif',
            'font-size': 22,
            'font-weight': 700
          },
          'main'
        )
      );
      svg.appendChild(
        svgEl('rect', {
          x: 546,
          y: 77,
          width: 84,
          height: 24,
          rx: 2,
          fill: '#EFECE5',
          stroke: '#C5BFB2',
          'stroke-width': 1
        })
      );
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 588,
            y: 93,
            'text-anchor': 'middle',
            fill: '#14151A',
            'font-family': 'JetBrains Mono, monospace',
            'font-size': 12.5,
            'font-weight': 700
          },
          mainSha
        )
      );
      svg.appendChild(
        svgEl('rect', {
          x: 478,
          y: 112,
          width: 208,
          height: 24,
          rx: 2,
          fill: '#EDF9F0',
          stroke: '#16A34A',
          'stroke-width': 1
        })
      );
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 582,
            y: 128,
            'text-anchor': 'middle',
            fill: '#15803D',
            'font-family': 'JetBrains Mono, Pretendard Variable, sans-serif',
            'font-size': 11.5,
            'font-weight': 700
          },
          `QA ${qaPassed}/${qaTotal} + 감사관 PASS`
        )
      );

      // Connectors Center -> Right
      svg.appendChild(
        svgEl('path', {
          d: 'M702 82 H758 V56 H810',
          fill: 'none',
          stroke: '#E5392D',
          'stroke-width': 2,
          'marker-end': 'url(#arrow-vermilion)'
        })
      );
      svg.appendChild(
        svgEl('rect', {
          x: 720,
          y: 45,
          width: 70,
          height: 20,
          rx: 2,
          fill: '#FFF5F4',
          stroke: '#E5392D',
          'stroke-width': 1
        })
      );
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 755,
            y: 58.5,
            'text-anchor': 'middle',
            fill: '#E5392D',
            'font-family': 'Pretendard Variable, sans-serif',
            'font-size': 11,
            'font-weight': 700
          },
          '자동 빌드'
        )
      );

      svg.appendChild(
        svgEl('path', {
          d: 'M702 108 H758 V160 H810',
          fill: 'none',
          stroke: '#14151A',
          'stroke-width': 1.75,
          'marker-end': 'url(#arrow-ink)'
        })
      );
      svg.appendChild(
        svgEl('rect', {
          x: 726,
          y: 149,
          width: 58,
          height: 20,
          rx: 2,
          fill: '#FAF8F4',
          stroke: '#14151A',
          'stroke-width': 1
        })
      );
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 755,
            y: 162.5,
            'text-anchor': 'middle',
            fill: '#14151A',
            'font-family': 'Pretendard Variable, sans-serif',
            'font-size': 11,
            'font-weight': 700
          },
          '웹 배포'
        )
      );

      // Output 1: GitHub Release
      svg.appendChild(
        svgEl('rect', {
          x: 816,
          y: 16,
          width: 284,
          height: 86,
          rx: 4,
          fill: '#FFF6F5',
          stroke: '#E5392D',
          'stroke-width': 2
        })
      );
      svg.appendChild(svgEl('rect', { x: 816, y: 16, width: 6, height: 86, rx: 1, fill: '#E5392D' }));
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 834,
            y: 37,
            fill: '#E5392D',
            'font-family': 'JetBrains Mono, monospace',
            'font-size': 10.5,
            'font-weight': 700
          },
          'GITHUB RELEASE · VULKAN FORWARD+'
        )
      );
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 834,
            y: 64,
            fill: '#14151A',
            'font-family': 'Space Grotesk, Pretendard Variable, sans-serif',
            'font-size': 16.5,
            'font-weight': 700
          },
          `${relVer} · HeroCraft-win64.zip`
        )
      );
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 834,
            y: 86,
            fill: '#545764',
            'font-family': 'JetBrains Mono, monospace',
            'font-size': 12
          },
          `${relSize} ZIP (−42%) · 3드라이버`
        )
      );

      // Output 2: gh-pages
      svg.appendChild(
        svgEl('rect', {
          x: 816,
          y: 120,
          width: 284,
          height: 78,
          rx: 4,
          fill: '#FAF8F4',
          stroke: '#14151A',
          'stroke-width': 1.5
        })
      );
      svg.appendChild(svgEl('rect', { x: 816, y: 120, width: 5, height: 78, rx: 1, fill: '#14151A' }));
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 834,
            y: 141,
            fill: '#545764',
            'font-family': 'JetBrains Mono, monospace',
            'font-size': 10.5,
            'font-weight': 700
          },
          'GH-PAGES · 5탭 + BioForge Intelligence'
        )
      );
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 834,
            y: 165,
            fill: '#14151A',
            'font-family': 'Space Grotesk, Pretendard Variable, sans-serif',
            'font-size': 15.5,
            'font-weight': 700
          },
          'emped-team.github.io/emped'
        )
      );
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 834,
            y: 186,
            fill: '#545764',
            'font-family': 'JetBrains Mono, monospace',
            'font-size': 11.5
          },
          '게임 · 시사 · 오피스 · 12모듈 · 관제'
        )
      );
    }

    if (mobileWrap) {
      clearNode(mobileWrap);
      const stack = el('div', { className: 'mflow-stack' });
      const topRow = el('div', { className: 'mflow-row-split' });

      const n1 = el('div', { className: 'mflow-node is-cobalt' });
      n1.appendChild(el('div', { className: 'mflow-kicker mono' }, 'CO-FOUNDER'));
      n1.appendChild(el('div', { className: 'mflow-title' }, '정원 브랜치 (충돌 보호)'));
      n1.appendChild(el('div', { className: 'mflow-sub mono' }, v4Sha));

      const n2 = el('div', { className: 'mflow-node is-ink' });
      n2.appendChild(el('div', { className: 'mflow-kicker mono' }, 'SWARM'));
      n2.appendChild(el('div', { className: 'mflow-title' }, 'antigravity/* (12모듈)'));
      n2.appendChild(el('div', { className: 'mflow-sub mono' }, workSha));

      topRow.append(n1, n2);
      stack.appendChild(topRow);
      stack.appendChild(el('div', { className: 'mflow-arrow mono' }, '↓ 병합 (QA 게이트 통과)'));

      const gate = el('div', { className: 'mflow-node is-emerald' });
      gate.appendChild(el('div', { className: 'mflow-kicker mono' }, 'STABLE MAIN · QA GATE'));
      gate.appendChild(
        el('div', { className: 'mflow-title' }, `main @ ${mainSha} · QA ${qaPassed}/${qaTotal} + 감사관 PASS`)
      );
      stack.appendChild(gate);
      stack.appendChild(el('div', { className: 'mflow-arrow mono' }, '↓ 자동 빌드 & 웹 배포'));

      const outRow = el('div', { className: 'mflow-row-split' });
      const o1 = el('div', { className: 'mflow-node is-vermilion' });
      o1.appendChild(el('div', { className: 'mflow-kicker mono' }, 'GITHUB RELEASE'));
      o1.appendChild(el('div', { className: 'mflow-title' }, `${relVer} · HeroCraft-win64.zip`));
      o1.appendChild(el('div', { className: 'mflow-sub mono' }, `Vulkan Forward+ · ${relSize}`));

      const o2 = el('div', { className: 'mflow-node is-ink' });
      o2.appendChild(el('div', { className: 'mflow-kicker mono' }, 'GH-PAGES'));
      o2.appendChild(el('div', { className: 'mflow-title' }, '5탭 포털 + BioForge Intelligence'));
      o2.appendChild(el('div', { className: 'mflow-sub mono' }, 'emped-team.github.io/emped'));
      outRow.append(o1, o2);
      stack.appendChild(outRow);

      const iso = el('div', { className: 'mflow-node is-isolated' });
      iso.appendChild(el('div', { className: 'mflow-kicker mono' }, '미병합 격리'));
      iso.appendChild(el('div', { className: 'mflow-title' }, `test-unified-strinova-rebuild (${isoSha})`));
      iso.appendChild(el('div', { className: 'mflow-sub' }, '실험 브랜치 · main 미유입'));
      stack.appendChild(iso);

      mobileWrap.appendChild(stack);
    }
  }

  function renderGitAndDeliveriesDrawers(gitSnapshot, deliveriesData) {
    const commitsTbody = document.getElementById('commits-tbody');
    if (commitsTbody && gitSnapshot && Array.isArray(gitSnapshot.recent_commits)) {
      clearNode(commitsTbody);
      gitSnapshot.recent_commits.slice(0, 12).forEach((c) => {
        const tr = el('tr');
        const tdSha = el('td');
        tdSha.appendChild(
          el(
            'a',
            {
              className: 'sha-link',
              href: c.url || `https://github.com/emped-team/emped/commit/${c.sha}`,
              target: '_blank',
              rel: 'noopener'
            },
            c.sha || ''
          )
        );
        tr.append(
          tdSha,
          el('td', { className: 'mono' }, formatKstShort(c.date)),
          el('td', {}, c.author || ''),
          el('td', {}, c.subject || '')
        );
        commitsTbody.appendChild(tr);
      });
    }

    const branchesTbody = document.getElementById('branches-tbody');
    if (branchesTbody && gitSnapshot && Array.isArray(gitSnapshot.branches)) {
      clearNode(branchesTbody);
      gitSnapshot.branches.forEach((b) => {
        const tr = el('tr');
        const tdName = el('td', { className: 'mono' });
        tdName.appendChild(
          el(
            'a',
            {
              className: 'sha-link',
              href: b.url || 'https://github.com/emped-team/emped',
              target: '_blank',
              rel: 'noopener'
            },
            b.name || ''
          )
        );
        tr.append(
          tdName,
          el('td', {}, b.role || ''),
          el('td', { className: 'mono' }, b.sha || ''),
          el('td', { className: 'num' }, `+${b.ahead_of_main || 0} / −${b.behind_main || 0}`)
        );
        branchesTbody.appendChild(tr);
      });
    }

    const deliveriesTbody = document.getElementById('deliveries-tbody');
    if (deliveriesTbody && deliveriesData && Array.isArray(deliveriesData.deliveries)) {
      clearNode(deliveriesTbody);
      deliveriesData.deliveries.forEach((d) => {
        const tr = el('tr');
        const isPass = String(d.status || '').toLowerCase() === 'pass';
        const tdStatus = el('td');
        tdStatus.appendChild(
          el('span', { className: `status-pill ${isPass ? 'is-pass' : 'is-hold'}` }, isPass ? 'PASS' : 'HOLD')
        );
        const tdLink = el('td');
        tdLink.appendChild(
          el('a', { className: 'sha-link', href: normalizeReportHref(d.report) }, '리포트 열기 →')
        );
        if (d.reels_url) {
          tdLink.appendChild(document.createTextNode(' · '));
          tdLink.appendChild(
            el(
              'a',
              {
                className: 'sha-link',
                href: normalizeAssetHref(d.reels_url),
                target: '_blank',
                rel: 'noopener',
                title: d.reels_title || 'Remotion v2 9:16 릴스 시사본'
              },
              '릴스 시사 ▶'
            )
          );
        }
        tr.append(
          el('td', { className: 'mono' }, `${d.date || ''} ${d.slot || ''}`.trim()),
          tdStatus,
          el('td', {}, d.title || ''),
          tdLink
        );
        deliveriesTbody.appendChild(tr);
      });
    }

    if (window.location.hash === '#deliveries') {
      const delDrawer = document.getElementById('deliveries');
      if (delDrawer && delDrawer.tagName === 'DETAILS') {
        delDrawer.open = true;
      }
    }
  }

  function setupLivingOffice() {
    const zones = Array.from(document.querySelectorAll('.office-zone'));
    const cards = Array.from(document.querySelectorAll('#plain-activity-cards .activity-card'));
    if (!zones.length || !cards.length) return;

    const zoneToCardRef = {
      cofounders: 'director',
      director: 'director',
      workers: 'workers',
      auditors: 'workers',
      wiki: 'reels',
      reels: 'reels'
    };

    const focusCardForZone = (zoneId) => {
      const ref = zoneToCardRef[zoneId] || '';
      cards.forEach((card) => {
        card.classList.toggle('is-highlighted', Boolean(ref) && card.dataset.zoneRef === ref);
      });
    };

    zones.forEach((zone) => {
      const zoneId = zone.getAttribute('data-zone-id') || '';
      zone.addEventListener('click', () => focusCardForZone(zoneId));
      zone.addEventListener('keydown', (ev) => {
        if (ev.key === 'Enter' || ev.key === ' ') {
          ev.preventDefault();
          focusCardForZone(zoneId);
        }
      });
    });
  }

  function normalizeAssetHref(assetPath) {
    const raw = String(assetPath || '').trim();
    if (!raw) return '';
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    if (raw.startsWith('../../')) return raw;
    if (raw.startsWith('../')) return `${ROOT_PREFIX}${raw.slice(3)}`;
    if (raw.startsWith('./')) return `${ROOT_PREFIX}${raw.slice(2)}`;
    return `${ROOT_PREFIX}${raw.replace(/^\/+/, '')}`;
  }

  function setupReelsScreening(reelsData) {
    const videoEl = document.getElementById('reel-preview-video');
    const titleEl = document.getElementById('reel-title');
    const specEl = document.getElementById('reel-spec');
    const summaryEl = document.getElementById('reel-summary');
    const captionEl = document.getElementById('reel-caption-text');
    const playBtn = document.getElementById('reel-unmute-play-btn');
    const playLabel = document.getElementById('reel-play-label');
    const copyBtn = document.getElementById('reel-copy-caption-btn');
    const copyFeedback = document.getElementById('reel-copy-feedback');
    const statusNote = document.getElementById('reel-status-note');
    if (!videoEl && !copyBtn) return;

    const item =
      reelsData && Array.isArray(reelsData.reels) && reelsData.reels[0]
        ? reelsData.reels[0]
        : reelsData && Array.isArray(reelsData.items) && reelsData.items[0]
          ? reelsData.items[0]
          : reelsData && Array.isArray(reelsData.pilots) && reelsData.pilots[0]
            ? reelsData.pilots[0]
            : reelsData && typeof reelsData === 'object' && !Array.isArray(reelsData)
              ? reelsData
              : null;

    if (item) {
      if (titleEl && item.title) {
        const prefix = item.id === 'pilot_01_combat_xray' && !String(item.title).includes('파일럿')
          ? '파일럿 #01 · '
          : '';
        titleEl.textContent = `${prefix}${String(item.title)}`;
      }
      if (specEl) {
        const resText =
          item.resolution || (item.width && item.height ? `${item.width}×${item.height}` : '');
        const voiceText = item.voice
          ? `edge-tts 한국어 나레이션 (${item.voice})`
          : item.tts || '';
        const specText =
          item.spec ||
          [
            item.duration_sec ? `${Math.round(Number(item.duration_sec))}초` : item.duration || '',
            resText,
            item.file_mb ? `${Number(item.file_mb).toFixed(1)} MB` : '',
            voiceText
          ]
            .filter(Boolean)
            .join(' · ');
        if (specText) specEl.textContent = specText;
      }
      if (summaryEl && (item.subtitle || item.summary || item.hook || item.description)) {
        summaryEl.textContent = String(item.subtitle || item.summary || item.hook || item.description);
      }
      const rawCap = item.copyable_caption || item.caption || '';
      const hashStr = item.hashtags_line
        ? String(item.hashtags_line)
        : Array.isArray(item.hashtags)
          ? item.hashtags.join(' ')
          : String(item.hashtags || '');
      if (captionEl && (rawCap || hashStr)) {
        const fullCap = [rawCap, hashStr].filter(Boolean).join('\n\n').trim();
        if (fullCap) captionEl.textContent = fullCap;
      }
      if (videoEl) {
        const videoHref = normalizeAssetHref(item.video || item.video_path || item.src || '');
        const posterHref = normalizeAssetHref(item.poster || item.poster_path || item.thumbnail || '');
        if (posterHref) videoEl.setAttribute('poster', posterHref);
        if (videoHref) {
          const sourceEl = videoEl.querySelector('source');
          if (sourceEl) {
            sourceEl.setAttribute('src', videoHref);
            videoEl.load();
          } else {
            videoEl.setAttribute('src', videoHref);
          }
        }
      }
    }

    const setNote = (isErr, msg) => {
      if (!statusNote) return;
      statusNote.classList.toggle('is-err', Boolean(isErr));
      statusNote.textContent = msg;
    };

    if (videoEl && playBtn) {
      const syncBtnLabel = () => {
        if (!playLabel) return;
        playLabel.textContent = videoEl.paused ? '음성 켜고 미리보기' : '일시정지';
      };

      videoEl.addEventListener('play', () => {
        syncBtnLabel();
        setNote(false, videoEl.muted ? '음소거 상태로 재생 중' : '음성 켜짐 · 9:16 시사 재생 중');
      });
      videoEl.addEventListener('pause', syncBtnLabel);
      videoEl.addEventListener('ended', () => {
        syncBtnLabel();
        setNote(false, '시사 완료 — 버튼을 눌러 다시 재생할 수 있어요.');
      });
      videoEl.addEventListener('error', () => {
        syncBtnLabel();
        setNote(true, '파일럿 #01 영상 파일 대기 중 (릴스 공장에서 합성 완료 시 자동 재생됩니다).');
      });

      playBtn.addEventListener('click', () => {
        if (videoEl.paused) {
          videoEl.muted = false;
          const p = videoEl.play();
          if (p && typeof p.catch === 'function') {
            p.catch((err) => {
              if (err && err.name === 'AbortError') return;
              setNote(true, '영상 파일이 아직 준비 중이거나 재생할 수 없습니다.');
            });
          }
        } else {
          videoEl.pause();
        }
      });
    }

    if (copyBtn && captionEl) {
      let copyTimer = null;
      const showCopied = (ok) => {
        if (copyFeedback) copyFeedback.textContent = ok ? '복사 완료!' : '수동 복사 필요';
        if (copyTimer) window.clearTimeout(copyTimer);
        copyTimer = window.setTimeout(() => {
          if (copyFeedback) copyFeedback.textContent = '';
        }, 2200);
      };

      copyBtn.addEventListener('click', async () => {
        const text = (captionEl.textContent || '').trim();
        if (!text) return;
        try {
          if (navigator.clipboard && typeof navigator.clipboard.writeText === 'function') {
            await navigator.clipboard.writeText(text);
            showCopied(true);
            return;
          }
        } catch (_err) {
          // fallback below
        }
        try {
          const ta = document.createElement('textarea');
          ta.value = text;
          ta.setAttribute('readonly', '');
          ta.style.position = 'fixed';
          ta.style.opacity = '0';
          document.body.appendChild(ta);
          ta.select();
          const ok = document.execCommand('copy');
          document.body.removeChild(ta);
          showCopied(Boolean(ok));
        } catch (_err2) {
          showCopied(false);
        }
      });
    }
  }

  function renderHandoffLogs(studioLive) {
    const listEl = document.getElementById('handoff-list');
    if (!listEl || !studioLive || !Array.isArray(studioLive.handoff_logs)) return;
    clearNode(listEl);
    studioLive.handoff_logs.slice(0, 8).forEach((entry) => {
      const li = el('li', { className: 'handoff-item' });
      const head = [entry.time, entry.context].filter(Boolean).join(' · ');
      li.appendChild(el('div', { className: 'handoff-time mono' }, head));
      const cleanSummary = String(entry.summary || '');
      li.appendChild(
        el('p', { className: 'handoff-text' }, cleanSummary.length > 260 ? `${cleanSummary.slice(0, 257)}...` : cleanSummary)
      );
      listEl.appendChild(li);
    });
  }

  /* ---------- Tab 3 (Modules): Before/After 3s Videos & 1-Click CC0 SFX Audition ---------- */

  function setupCompareVideos() {
    const videos = Array.from(document.querySelectorAll('.compare-video'));
    const toggleBtn = document.getElementById('compare-video-toggle');
    if (!videos.length) return;

    const reducedMotionQuery = window.matchMedia('(prefers-reduced-motion: reduce)');
    let isPaused = reducedMotionQuery.matches;

    const syncToggleUi = () => {
      if (!toggleBtn) return;
      toggleBtn.classList.toggle('is-paused', isPaused);
      toggleBtn.setAttribute('aria-pressed', isPaused ? 'true' : 'false');
      toggleBtn.setAttribute('aria-label', isPaused ? '비교 영상 재생' : '비교 영상 일시정지');
      toggleBtn.textContent = isPaused ? '▶ 재생' : '일시정지';
    };

    const applyPlaybackState = () => {
      videos.forEach((vid) => {
        if (isPaused) {
          vid.pause();
        } else {
          const p = vid.play();
          if (p && typeof p.catch === 'function') p.catch(() => {});
        }
      });
      syncToggleUi();
    };

    videos.forEach((vid) => {
      if (reducedMotionQuery.matches) {
        vid.removeAttribute('autoplay');
        vid.pause();
      }
      vid.addEventListener('click', () => {
        isPaused = !isPaused;
        applyPlaybackState();
      });
    });

    if (toggleBtn) {
      toggleBtn.addEventListener('click', () => {
        isPaused = !isPaused;
        applyPlaybackState();
      });
    }

    if (typeof reducedMotionQuery.addEventListener === 'function') {
      reducedMotionQuery.addEventListener('change', (ev) => {
        if (ev.matches) {
          isPaused = true;
          applyPlaybackState();
        }
      });
    }

    applyPlaybackState();
  }

  function extractSfxMetadataMap(auditionData) {
    const map = new Map();
    if (!auditionData || typeof auditionData !== 'object') return map;

    const register = (key, entry) => {
      if (!key || !entry || typeof entry !== 'object') return;
      map.set(String(key).toLowerCase(), entry);
    };

    const list =
      Array.isArray(auditionData)
        ? auditionData
        : Array.isArray(auditionData.samples)
          ? auditionData.samples
          : Array.isArray(auditionData.clips)
            ? auditionData.clips
            : Array.isArray(auditionData.items)
              ? auditionData.items
              : null;

    if (list) {
      list.forEach((item) => {
        if (!item || typeof item !== 'object') return;
        register(item.key, item);
        register(item.id, item);
        register(item.slug, item);
        register(item.sublabel, item);
        register(item.category, item);
        if (item.file || item.src || item.path) {
          const fname = String(item.file || item.src || item.path).split('/').pop();
          register(fname, item);
        }
      });
    } else if (auditionData.samples && typeof auditionData.samples === 'object') {
      Object.entries(auditionData.samples).forEach(([k, v]) => register(k, v));
    } else {
      Object.entries(auditionData).forEach(([k, v]) => {
        if (v && typeof v === 'object' && !Array.isArray(v)) register(k, v);
      });
    }

    return map;
  }

  function setupSfxAudition(auditionData) {
    const buttons = Array.from(document.querySelectorAll('.sfx-btn'));
    const statusBar = document.getElementById('sfx-status-bar');
    const statusText = document.getElementById('sfx-status-text');
    const sourceMeta = document.getElementById('sfx-source-meta');
    const packPill = document.getElementById('sfx-pack-pill');
    if (!buttons.length) return;

    const metaMap = extractSfxMetadataMap(auditionData);
    const globalLicense =
      (auditionData && (auditionData.license || auditionData.pack_license)) || 'CC0 1.0';
    const globalPack =
      (auditionData && (auditionData.source_pack || auditionData.pack || auditionData.source)) ||
      (auditionData && auditionData.total_combat_cc0_samples
        ? `실녹음 ${auditionData.total_combat_cc0_samples}종`
        : '실녹음 타격 팩');

    if (packPill && auditionData) {
      const shortLic = String(globalLicense).replace(/\s+Universal$/i, '');
      packPill.textContent = `${shortLic} · ${globalPack}`;
    }

    let currentAudio = null;
    let activeBtn = null;
    let playToken = 0;

    const getMetaForButton = (btn) => {
      const key = (btn.dataset.sfxKey || '').toLowerCase();
      const sub = (btn.dataset.sfxSublabel || '').toLowerCase();
      const fname = (btn.dataset.sfxSrc || '').split('/').pop().toLowerCase();
      return metaMap.get(key) || metaMap.get(sub) || metaMap.get(fname) || null;
    };

    const formatSourceBadge = (meta) => {
      const lic = (meta && meta.license) || globalLicense || 'CC0 1.0';
      const pack =
        (meta && (meta.source_pack || meta.pack || meta.source || meta.author || meta.attribution)) ||
        globalPack ||
        '실녹음 타격 팩';
      return `${lic} · ${pack}`;
    };

    const resetButtonUi = (btn) => {
      if (!btn) return;
      btn.classList.remove('is-playing', 'is-error');
      btn.setAttribute('aria-pressed', 'false');
      const glyph = btn.querySelector('.sfx-btn-glyph');
      const nameEl = btn.querySelector('.sfx-btn-name');
      if (glyph) glyph.textContent = '▶';
      if (nameEl) nameEl.textContent = btn.dataset.sfxLabel || '';
    };

    const setStatus = (tone, message, badgeText) => {
      if (statusBar) {
        statusBar.classList.remove('is-playing', 'is-ready', 'is-err');
        if (tone) statusBar.classList.add(`is-${tone}`);
      }
      if (statusText) statusText.textContent = message;
      if (sourceMeta && badgeText) sourceMeta.textContent = badgeText;
    };

    const stopCurrent = () => {
      if (currentAudio) {
        try {
          currentAudio.pause();
          currentAudio.currentTime = 0;
        } catch (_err) {
          // ignore
        }
        currentAudio = null;
      }
      if (activeBtn) {
        resetButtonUi(activeBtn);
        activeBtn = null;
      }
    };

    buttons.forEach((btn) => {
      btn.addEventListener('click', () => {
        const token = ++playToken;
        stopCurrent();

        const label = btn.dataset.sfxLabel || 'SFX';
        const sublabel = btn.dataset.sfxSublabel || '';
        const meta = getMetaForButton(btn);
        const src = btn.dataset.sfxSrc || '';
        const badgeText = formatSourceBadge(meta);

        if (!src) {
          btn.classList.add('is-error');
          setStatus('err', `오디오 경로가 비어 있습니다 (${label}).`, badgeText);
          return;
        }

        const audio = new Audio(src);
        audio.preload = 'auto';
        currentAudio = audio;
        activeBtn = btn;

        btn.classList.add('is-playing');
        btn.setAttribute('aria-pressed', 'true');
        const glyph = btn.querySelector('.sfx-btn-glyph');
        const nameEl = btn.querySelector('.sfx-btn-name');
        if (glyph) glyph.textContent = '■';
        if (nameEl) nameEl.textContent = `재생 중 · ${label}`;

        const durNote =
          meta && typeof meta.duration_sec === 'number' && meta.duration_sec > 0
            ? ` · ${meta.duration_sec.toFixed(2)}s`
            : '';
        setStatus('playing', `■ 재생 중 · ${label} (${sublabel}${durNote})`, badgeText);

        audio.addEventListener('ended', () => {
          if (token !== playToken) return;
          resetButtonUi(btn);
          if (activeBtn === btn) activeBtn = null;
          if (currentAudio === audio) currentAudio = null;
          setStatus('ready', `청음 완료 · ${label} (${sublabel}) — 다시 클릭해 반복 청음`, badgeText);
        });

        audio.addEventListener('error', () => {
          if (token !== playToken) return;
          resetButtonUi(btn);
          btn.classList.add('is-error');
          if (activeBtn === btn) activeBtn = null;
          if (currentAudio === audio) currentAudio = null;
          const fileName = src.split('/').pop();
          setStatus('err', `오디오 파일 대기 중 또는 로드 실패 (${fileName})`, badgeText);
        });

        try {
          audio.currentTime = 0;
          const playPromise = audio.play();
          if (playPromise && typeof playPromise.catch === 'function') {
            playPromise.catch((err) => {
              if (token !== playToken) return;
              if (err && err.name === 'AbortError') return;
              resetButtonUi(btn);
              btn.classList.add('is-error');
              if (activeBtn === btn) activeBtn = null;
              if (currentAudio === audio) currentAudio = null;
              const fileName = src.split('/').pop();
              setStatus('err', `오디오 재생 실패 (${fileName})`, badgeText);
            });
          }
        } catch (_err) {
          if (token !== playToken) return;
          resetButtonUi(btn);
          btn.classList.add('is-error');
          setStatus('err', `브라우저 오디오 재생을 시작할 수 없습니다 (${label}).`, badgeText);
        }
      });
    });
  }

  /* ---------- Tab 3 (Modules): 12-Module Architecture SVG & P1 Backlog ---------- */

  function detectP1Domains(roadmap) {
    const map = new Map();
    const backlog = roadmap && Array.isArray(roadmap.p1_backlog) ? roadmap.p1_backlog : [];
    const register = (domainId, itemId) => {
      if (!map.has(domainId)) map.set(domainId, []);
      if (!map.get(domainId).includes(itemId)) map.get(domainId).push(itemId);
    };

    backlog.forEach((item) => {
      if (isBacklogClosedOrReview(item)) return;
      const text = `${item.module || ''} ${item.title || ''} ${(item.paths || []).join(' ')}`.toLowerCase();
      if (text.includes('전투코어') || text.includes('fighter_base')) register('combat_core', item.id);
      if (text.includes('기술/콤보') || text.includes('moves/') || text.includes('combo_profile')) {
        register('moves_combos', item.id);
      }
      if (text.includes('아바타') || text.includes('리깅') || text.includes('combat_motion_choreographer')) {
        register('avatar_rig', item.id);
      }
      if (text.includes('vfx')) register('vfx', item.id);
      if (text.includes('넷코드') || text.includes('main.gd')) register('netcode', item.id);
    });

    if (map.size === 0 && backlog.length === 0) {
      register('combat_core', 'P1-02');
      register('moves_combos', 'P1-03');
      register('avatar_rig', 'P1-02');
      register('netcode', 'P1-01');
    }
    return map;
  }

  function renderFig2ModuleMap(moduleMap, roadmap, studioLive) {
    const domains = moduleMap && Array.isArray(moduleMap.domains) ? moduleMap.domains : [];
    const backlog = roadmap && Array.isArray(roadmap.p1_backlog) ? roadmap.p1_backlog : [];
    const openItems = backlog.filter((item) => !isBacklogClosedOrReview(item));
    const reviewItems = backlog.filter((item) => isBacklogClosedOrReview(item));
    const p1Map = detectP1Domains(roadmap);

    // P1 Backlog Board (Tab 3)
    const p1MetaEl = document.getElementById('p1-backlog-meta');
    if (p1MetaEl && backlog.length > 0) {
      p1MetaEl.textContent =
        reviewItems.length > 0
          ? `오픈 ${openItems.length}건 · 구현/검수 ${reviewItems.length}건`
          : `오픈 ${openItems.length}건`;
    }

    const p1ListEl = document.getElementById('p1-backlog-list');
    if (p1ListEl && backlog.length > 0) {
      clearNode(p1ListEl);
      backlog.forEach((item) => {
        const isReview = isBacklogClosedOrReview(item);
        const art = el('article', { className: `p1-item${isReview ? ' is-review' : ''}` });
        const meta = el('div', { className: 'p1-meta' });
        meta.append(
          el('span', { className: 'p1-id mono' }, item.id || 'P1'),
          el('span', { className: 'p1-mod' }, item.module || ''),
          el(
            'span',
            { className: `status-pill ${isReview ? 'is-pass' : 'is-p1'}` },
            item.status_label || (isReview ? '검수 중' : 'OPEN')
          )
        );
        const paths = el('div', { className: 'p1-paths' });
        (item.paths || []).forEach((p) => paths.appendChild(el('code', {}, p)));
        art.append(
          meta,
          el('h3', { className: 'p1-title' }, item.title || ''),
          el('p', { className: 'p1-detail' }, item.detail || ''),
          paths
        );
        p1ListEl.appendChild(art);
      });
    }

    if (domains.length === 0) return;

    const byId = new Map(domains.map((d) => [d.id, d]));
    const summary = moduleMap.summary || {};

    const metaEl = document.getElementById('fig2-meta');
    if (metaEl) {
      const totalLoc = Number(summary.total_lines || 95081).toLocaleString('ko-KR');
      metaEl.textContent = `모놀리스 ${summary.monolith_count ?? 0}개 · 리프 모듈 ${summary.extracted_file_count ?? 9}개 · P1 대기 ${openItems.length}건 · ${totalLoc} LOC`;
    }

    const getDomain = (id) =>
      byId.get(id) || {
        id,
        index: '00',
        name_kr: id,
        owner_group: 'track_a',
        status: 'CLEAN MODULE',
        total_lines: 0,
        extracted_count: 0
      };

    const svg = document.getElementById('fig2-svg');
    if (svg) {
      clearNode(svg);
      svg.appendChild(svgEl('title', { id: 'fig2-title' }, '12모듈 게임 아키텍처 블록 다이어그램 및 진행 게이지'));
      svg.appendChild(
        svgEl(
          'desc',
          { id: 'fig2-desc' },
          '전투·물리 코어, 3D 카툰·VFX·아레나, UI·넷코드·PVE·사운드, 전수 QA 및 3종 독립 감사관 게이트로 구성된 12모듈 구조입니다.'
        )
      );

      const defs = svgEl('defs');
      [
        ['m2-arrow-ink', '#14151A'],
        ['m2-arrow-emerald', '#16A34A']
      ].forEach(([id, fill]) => {
        const mk = svgEl('marker', {
          id,
          viewBox: '0 0 10 10',
          refX: '8',
          refY: '5',
          markerWidth: '6',
          markerHeight: '6',
          orient: 'auto'
        });
        mk.appendChild(svgEl('path', { d: 'M0 1 L8 5 L0 9 Z', fill }));
        defs.appendChild(mk);
      });
      svg.appendChild(defs);

      const drawCard = (d, x, y, w, h, compact) => {
        const isJungwon = d.owner_group === 'jungwon';
        const hasP1 = p1Map.has(d.id);
        const gaugePct = hasP1 ? (d.status === 'CLEAN MODULE' || d.status === 'MODULARIZED' ? 0.84 : 0.8) : 1.0;

        svg.appendChild(
          svgEl('rect', {
            x,
            y,
            width: w,
            height: h,
            rx: 3,
            fill: hasP1 ? '#FFFBEB' : '#FAF8F4',
            stroke: hasP1 ? '#D97706' : '#C5BFB2',
            'stroke-width': hasP1 ? 1.5 : 1.25
          })
        );

        const padX = compact ? 9 : 12;
        svg.appendChild(
          svgEl(
            'text',
            {
              x: x + padX,
              y: y + 19,
              fill: '#545764',
              'font-family': 'JetBrains Mono, monospace',
              'font-size': 11,
              'font-weight': 700
            },
            d.index || ''
          )
        );

        const pillLabel = isJungwon ? '정원 v4' : (compact ? '스웜' : '동적 스웜');
        const pillW = isJungwon ? 52 : (compact ? 46 : 58);
        const pillX = x + w - padX - pillW;
        svg.appendChild(
          svgEl('rect', {
            x: pillX,
            y: y + 7,
            width: pillW,
            height: 17,
            rx: 2,
            fill: isJungwon ? '#1D4ED8' : '#14151A'
          })
        );
        svg.appendChild(
          svgEl(
            'text',
            {
              x: pillX + pillW / 2,
              y: y + 19,
              'text-anchor': 'middle',
              fill: isJungwon ? '#FFFFFF' : '#FAF8F4',
              'font-family': 'Pretendard Variable, sans-serif',
              'font-size': 10,
              'font-weight': 700
            },
            pillLabel
          )
        );

        svg.appendChild(
          svgEl(
            'text',
            {
              x: x + padX,
              y: y + 43,
              fill: '#14151A',
              'font-family': 'Pretendard Variable, sans-serif',
              'font-size': compact && String(d.name_kr).length >= 7 ? 13 : 14,
              'font-weight': 700
            },
            d.name_kr || ''
          )
        );

        const barW = w - padX * 2;
        const barY = compact ? y + 56 : y + 54;
        svg.appendChild(svgEl('rect', { x: x + padX, y: barY, width: barW, height: 7, rx: 2, fill: '#E6DFD1' }));
        svg.appendChild(
          svgEl('rect', {
            x: x + padX,
            y: barY,
            width: Math.round(barW * gaugePct),
            height: 7,
            rx: 2,
            fill: hasP1 ? '#D97706' : '#16A34A'
          })
        );

        const footY = compact ? y + 85 : y + 83;
        if (hasP1) {
          const chipW = compact ? 50 : 56;
          svg.appendChild(
            svgEl('rect', {
              x: x + padX,
              y: footY - 13,
              width: chipW,
              height: 18,
              rx: 2,
              fill: '#FFF1F0',
              stroke: '#E5392D',
              'stroke-width': 1
            })
          );
          svg.appendChild(
            svgEl(
              'text',
              {
                x: x + padX + chipW / 2,
                y: footY - 0.5,
                'text-anchor': 'middle',
                fill: '#E5392D',
                'font-family': 'Pretendard Variable, sans-serif',
                'font-size': 10.5,
                'font-weight': 700
              },
              'P1 대기'
            )
          );
          if (!compact) {
            svg.appendChild(
              svgEl(
                'text',
                {
                  x: x + padX + chipW + 7,
                  y: footY,
                  fill: '#545764',
                  'font-family': 'JetBrains Mono, sans-serif',
                  'font-size': 10.5
                },
                (p1Map.get(d.id) || []).join('·')
              )
            );
          }
        } else {
          const okText =
            d.extracted_count > 0
              ? (compact ? '분리 · PASS' : `분리완료 · PASS (리프 ${d.extracted_count})`)
              : (compact ? '클린 · PASS' : '클린모듈 · PASS');
          svg.appendChild(
            svgEl(
              'text',
              {
                x: x + padX,
                y: footY,
                fill: '#15803D',
                'font-family': 'Pretendard Variable, sans-serif',
                'font-size': compact ? 10.5 : 11.5,
                'font-weight': 700
              },
              okText
            )
          );
        }

        svg.appendChild(
          svgEl(
            'text',
            {
              x: x + w - padX,
              y: footY,
              'text-anchor': 'end',
              fill: '#545764',
              'font-family': 'JetBrains Mono, monospace',
              'font-size': compact ? 10.5 : 11
            },
            formatLocShort(d.total_lines)
          )
        );
      };

      // ZONE 1
      svg.appendChild(
        svgEl('rect', {
          x: 14,
          y: 12,
          width: 466,
          height: 156,
          rx: 4,
          fill: '#F5F3EE',
          stroke: '#C5BFB2',
          'stroke-width': 1.25,
          'stroke-dasharray': '5 3'
        })
      );
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 26,
            y: 31,
            fill: '#545764',
            'font-family': 'JetBrains Mono, Pretendard Variable, sans-serif',
            'font-size': 11.5,
            'font-weight': 700
          },
          'ZONE 1 · 전투 · 물리 코어'
        )
      );
      ['combat_core', 'moves_combos', 'hit_physics'].forEach((id, idx) => {
        drawCard(getDomain(id), 26 + idx * 151, 42, 140, 114, true);
      });

      // Connector Zone 1 -> Zone 2
      svg.appendChild(
        svgEl('line', {
          x1: 482,
          y1: 98,
          x2: 526,
          y2: 98,
          stroke: '#14151A',
          'stroke-width': 1.5,
          'marker-end': 'url(#m2-arrow-ink)'
        })
      );
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 506,
            y: 88,
            'text-anchor': 'middle',
            fill: '#545764',
            'font-family': 'Pretendard Variable, sans-serif',
            'font-size': 10.5,
            'font-weight': 700
          },
          '연출'
        )
      );

      // ZONE 2
      svg.appendChild(
        svgEl('rect', {
          x: 532,
          y: 12,
          width: 574,
          height: 156,
          rx: 4,
          fill: '#F5F3EE',
          stroke: '#C5BFB2',
          'stroke-width': 1.25,
          'stroke-dasharray': '5 3'
        })
      );
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 544,
            y: 31,
            fill: '#545764',
            'font-family': 'JetBrains Mono, Pretendard Variable, sans-serif',
            'font-size': 11.5,
            'font-weight': 700
          },
          'ZONE 2 · 3D 카툰 · VFX · 아레나'
        )
      );
      ['vfx', 'shaders', 'avatar_rig', 'arena'].forEach((id, idx) => {
        drawCard(getDomain(id), 544 + idx * 140, 42, 131, 114, true);
      });

      // Vertical Connectors Row 1 -> Row 2
      svg.appendChild(
        svgEl('line', {
          x1: 247,
          y1: 168,
          x2: 247,
          y2: 191,
          stroke: '#14151A',
          'stroke-width': 1.5,
          'marker-end': 'url(#m2-arrow-ink)'
        })
      );
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 256,
            y: 185,
            fill: '#545764',
            'font-family': 'Pretendard Variable, sans-serif',
            'font-size': 11,
            'font-weight': 600
          },
          '상태 · HUD 전달'
        )
      );
      svg.appendChild(
        svgEl('line', {
          x1: 819,
          y1: 168,
          x2: 819,
          y2: 191,
          stroke: '#14151A',
          'stroke-width': 1.5,
          'marker-end': 'url(#m2-arrow-ink)'
        })
      );
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 828,
            y: 185,
            fill: '#545764',
            'font-family': 'Pretendard Variable, sans-serif',
            'font-size': 11,
            'font-weight': 600
          },
          '외형 · 룸 동기화'
        )
      );

      // ZONE 3
      svg.appendChild(
        svgEl('rect', {
          x: 14,
          y: 196,
          width: 1092,
          height: 142,
          rx: 4,
          fill: '#F5F3EE',
          stroke: '#C5BFB2',
          'stroke-width': 1.25,
          'stroke-dasharray': '5 3'
        })
      );
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 26,
            y: 215,
            fill: '#545764',
            'font-family': 'JetBrains Mono, Pretendard Variable, sans-serif',
            'font-size': 11.5,
            'font-weight': 700
          },
          'ZONE 3 · UI · 넷코드 · PVE · 사운드'
        )
      );
      ['ui_panels', 'netcode', 'pve_ai', 'sound'].forEach((id, idx) => {
        drawCard(getDomain(id), 26 + idx * 271, 226, 256, 100, false);
      });

      // Connectors Row 2 -> Row 3 Audit Gate
      [185, 560, 935].forEach((ax) => {
        svg.appendChild(
          svgEl('line', {
            x1: ax,
            y1: 338,
            x2: ax,
            y2: 362,
            stroke: '#16A34A',
            'stroke-width': 1.75,
            'marker-end': 'url(#m2-arrow-emerald)'
          })
        );
      });
      svg.appendChild(
        svgEl('rect', {
          x: 444,
          y: 343,
          width: 232,
          height: 19,
          rx: 2,
          fill: '#EDF9F0',
          stroke: '#16A34A',
          'stroke-width': 1
        })
      );
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 560,
            y: 356,
            'text-anchor': 'middle',
            fill: '#15803D',
            'font-family': 'Pretendard Variable, sans-serif',
            'font-size': 11,
            'font-weight': 700
          },
          '전 모듈 자동 QA · 3종 독립 감사 통과'
        )
      );

      // ZONE 4: QA Harness + 3 Physical Auditors
      const qaDomain = getDomain('qa_harness');
      const qaPassed = (studioLive && studioLive.qa_summary && studioLive.qa_summary.parallel_passed) || 30;
      const qaTotal = (studioLive && studioLive.qa_summary && studioLive.qa_summary.parallel_total) || 30;

      svg.appendChild(
        svgEl('rect', {
          x: 14,
          y: 368,
          width: 1092,
          height: 90,
          rx: 4,
          fill: '#F2FAF4',
          stroke: '#16A34A',
          'stroke-width': 1.75
        })
      );
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 26,
            y: 386,
            fill: '#15803D',
            'font-family': 'JetBrains Mono, Pretendard Variable, sans-serif',
            'font-size': 11,
            'font-weight': 700
          },
          'ZONE 4 · 전수 QA & 3종 실물 감사 게이트 (수정 권한 0% · 자가승인 원천 차단)'
        )
      );

      svg.appendChild(
        svgEl('rect', {
          x: 26,
          y: 395,
          width: 318,
          height: 54,
          rx: 3,
          fill: '#FAF8F4',
          stroke: '#16A34A',
          'stroke-width': 1.5
        })
      );
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 38,
            y: 414,
            fill: '#14151A',
            'font-family': 'Pretendard Variable, sans-serif',
            'font-size': 13.5,
            'font-weight': 700
          },
          `${qaDomain.index || '12'} ${qaDomain.name_kr || 'QA/하네스'}`
        )
      );
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 332,
            y: 414,
            'text-anchor': 'end',
            fill: '#15803D',
            'font-family': 'JetBrains Mono, monospace',
            'font-size': 11.5,
            'font-weight': 700
          },
          `${qaPassed}/${qaTotal} PASS`
        )
      );
      svg.appendChild(svgEl('rect', { x: 38, y: 422, width: 294, height: 6, rx: 2, fill: '#E6DFD1' }));
      svg.appendChild(svgEl('rect', { x: 38, y: 422, width: 294, height: 6, rx: 2, fill: '#16A34A' }));
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 38,
            y: 442,
            fill: '#545764',
            'font-family': 'JetBrains Mono, monospace',
            'font-size': 10.5
          },
          `117/0 룸룰 · 31 테스트 · ${formatLocShort(qaDomain.total_lines)} LOC`
        )
      );

      svg.appendChild(
        svgEl('line', {
          x1: 348,
          y1: 422,
          x2: 390,
          y2: 422,
          stroke: '#16A34A',
          'stroke-width': 1.75,
          'marker-end': 'url(#m2-arrow-emerald)'
        })
      );

      const auditors = [
        { tag: '[3D-ART]', role: '실GPU 5각도 픽셀 전담' },
        { tag: '[COMBAT-PHYSICS]', role: '접촉 프레임·물리 인과 전담' },
        { tag: '[WEB-UX]', role: '1280·390 실렌더 검수 전담' }
      ];
      auditors.forEach((a, i) => {
        const ax = 396 + i * 237;
        svg.appendChild(svgEl('rect', { x: ax, y: 395, width: 226, height: 54, rx: 3, fill: '#121318' }));
        svg.appendChild(svgEl('rect', { x: ax, y: 395, width: 226, height: 3, fill: '#16A34A' }));
        svg.appendChild(
          svgEl(
            'text',
            {
              x: ax + 14,
              y: 416,
              fill: '#FAF8F4',
              'font-family': 'JetBrains Mono, monospace',
              'font-size': 12,
              'font-weight': 700
            },
            a.tag
          )
        );
        svg.appendChild(
          svgEl(
            'text',
            {
              x: ax + 214,
              y: 416,
              'text-anchor': 'end',
              fill: '#98A0B3',
              'font-family': 'JetBrains Mono, monospace',
              'font-size': 10
            },
            '수정 0%'
          )
        );
        svg.appendChild(
          svgEl(
            'text',
            {
              x: ax + 14,
              y: 437,
              fill: '#DDD8CE',
              'font-family': 'Pretendard Variable, sans-serif',
              'font-size': 11.5
            },
            a.role
          )
        );
      });
    }

    // Mobile 2-Column Visual Gauge Grid
    const mobileWrap = document.getElementById('fig2-mobile');
    if (mobileWrap) {
      clearNode(mobileWrap);
      const zoneList = el('div', { className: 'mzone-list' });
      const zones = [
        { title: 'ZONE 1 · 전투 · 물리 코어', ids: ['combat_core', 'moves_combos', 'hit_physics'] },
        { title: 'ZONE 2 · 3D 카툰 · VFX · 아레나', ids: ['vfx', 'shaders', 'avatar_rig', 'arena'] },
        { title: 'ZONE 3 · UI · 넷코드 · PVE · 사운드', ids: ['ui_panels', 'netcode', 'pve_ai', 'sound'] }
      ];

      zones.forEach((z) => {
        const group = el('div', { className: 'mzone-group' });
        group.appendChild(el('div', { className: 'mzone-title mono' }, z.title));
        const grid = el('div', { className: 'mzone-grid' });

        z.ids.forEach((id) => {
          const d = getDomain(id);
          const hasP1 = p1Map.has(d.id);
          const isJw = d.owner_group === 'jungwon';
          const card = el('div', { className: `mmod-card${hasP1 ? ' is-p1' : ''}` });

          const head = el('div', { className: 'mmod-head' });
          head.appendChild(el('span', { className: 'mmod-idx mono' }, d.index));
          head.appendChild(
            el('span', { className: `mmod-owner ${isJw ? 'is-cobalt' : 'is-ink'}` }, isJw ? '정원 v4' : '스웜')
          );

          const track = el('div', { className: 'mmod-gauge-track' });
          const fill = el('div', { className: `mmod-gauge-fill${hasP1 ? ' is-p1' : ''}` });
          fill.style.width = hasP1 ? '82%' : '100%';
          track.appendChild(fill);

          const foot = el('div', { className: 'mmod-foot' });
          foot.appendChild(el('span', { className: hasP1 ? 'mmod-p1-chip' : '' }, hasP1 ? 'P1 대기' : 'PASS'));
          foot.appendChild(el('span', { className: 'mono' }, formatLocShort(d.total_lines)));

          card.append(head, el('div', { className: 'mmod-name' }, d.name_kr), track, foot);
          grid.appendChild(card);
        });

        group.appendChild(grid);
        zoneList.appendChild(group);
      });

      const z4 = el('div', { className: 'mzone-group' });
      z4.appendChild(el('div', { className: 'mzone-title mono' }, 'ZONE 4 · 전수 QA & 3종 실물 감사 게이트'));
      const qaD = getDomain('qa_harness');
      const qaPassed = (studioLive && studioLive.qa_summary && studioLive.qa_summary.parallel_passed) || 30;
      const qaTotal = (studioLive && studioLive.qa_summary && studioLive.qa_summary.parallel_total) || 30;
      const qaCard = el('div', { className: 'mmod-card' });
      const qaHead = el('div', { className: 'mmod-head' });
      qaHead.append(el('span', { className: 'mmod-idx mono' }, qaD.index), el('span', { className: 'mmod-owner is-ink' }, '감사관'));
      const qaTrack = el('div', { className: 'mmod-gauge-track' });
      const qaFill = el('div', { className: 'mmod-gauge-fill' });
      qaFill.style.width = '100%';
      qaTrack.appendChild(qaFill);
      const qaFoot = el('div', { className: 'mmod-foot' });
      qaFoot.append(el('span', {}, '117/0 룸룰'), el('span', { className: 'mono' }, formatLocShort(qaD.total_lines)));
      qaCard.append(qaHead, el('div', { className: 'mmod-name' }, `${qaD.name_kr} · ${qaPassed}/${qaTotal} PASS`), qaTrack, qaFoot);
      z4.appendChild(qaCard);

      const auditRow = el('div', { className: 'maudit-row mono' });
      ['[3D-ART]', '[COMBAT]', '[WEB-UX]'].forEach((label) => {
        const badge = el('div', { className: 'maudit-badge' });
        badge.append(document.createTextNode(label), el('br'), document.createTextNode('수정 0%'));
        auditRow.appendChild(badge);
      });
      z4.appendChild(auditRow);
      zoneList.appendChild(z4);
      mobileWrap.appendChild(zoneList);
    }

    const modTbody = document.getElementById('modules-tbody');
    if (modTbody) {
      clearNode(modTbody);
      domains.forEach((d) => {
        const tr = el('tr');
        const hasP1 = p1Map.has(d.id);
        const tdState = el('td');
        tdState.appendChild(
          el('span', { className: `status-pill ${hasP1 ? 'is-p1' : 'is-pass'}` }, hasP1 ? 'P1 대기' : d.status || 'PASS')
        );
        const tdFiles = el('td');
        const allFiles = (d.files || []).map((f) => f.path).concat((d.extracted_files || []).map((f) => f.path));
        allFiles.slice(0, 4).forEach((fp, i) => {
          if (i > 0) tdFiles.appendChild(document.createTextNode(' '));
          tdFiles.appendChild(el('code', {}, fp));
        });
        tr.append(
          el('td', { className: 'mono' }, `${d.index} ${d.name_kr}`),
          el('td', {}, d.owner_group === 'jungwon' ? '정원 v4 우선' : d.owner_group === 'auditor' ? '전문 감사관' : '동적 스웜'),
          tdState,
          tdFiles,
          el('td', { className: 'num' }, Number(d.total_lines || 0).toLocaleString('ko-KR'))
        );
        modTbody.appendChild(tr);
      });
    }
  }

  /* ---------- Tab 4 (Telemetry): Token Budget 15M Guardrail + Dept/Model SVG & Bottleneck Profiler ---------- */

  function renderFig3ATokenLedger(studioLive) {
    const today = studioLive && studioLive.token_ledger_today;
    const baseline = studioLive && studioLive.token_ledger_baseline_1204;
    if (!today) return;

    const todayM = Number(today.total_tokens || 0) / 1e6;
    const softCapM = Number(today.budget_cap_tokens || 15e6) / 1e6;

    let baseM = 58.0;
    if (baseline && Array.isArray(baseline.models) && baseline.models.length > 0) {
      const summed = baseline.models.reduce((acc, m) => acc + parseTokenMillions(m.total), 0);
      if (summed > 10) baseM = Math.round(summed * 10) / 10;
    }

    const savedPct = baseM > 0 ? Math.round(((baseM - todayM) / baseM) * 100) : 63;

    const metaEl = document.getElementById('fig3a-meta');
    if (metaEl) metaEl.textContent = `${todayM.toFixed(1)}M / ${baseM.toFixed(1)}M (−${savedPct}%)`;

    const capEl = document.getElementById('fig3a-caption');
    if (capEl) {
      capEl.textContent = `3분 폴링을 0토큰 이벤트 대기로 전환해 기준선(${baseM.toFixed(1)}M) 대비 일일 토큰을 ${savedPct}% 절감했으며, ${softCapM.toFixed(0)}M 상한 초과 시 비핵심 작업을 정지합니다.`;
    }

    const models = Array.isArray(today.models) ? today.models : [];
    let neonPct = 0;
    let carbonPct = 0;
    let otherPct = 0;
    models.forEach((m) => {
      const name = String(m.model || '').toLowerCase();
      const pct = Number(m.share_pct) || parseFloat(String(m.share || '0')) || 0;
      if (name.includes('neon')) neonPct += pct;
      else if (name.includes('carbon')) carbonPct += pct;
      else otherPct += pct;
    });
    if (neonPct + carbonPct + otherPct <= 0) {
      neonPct = 80.3;
      carbonPct = 14.0;
      otherPct = 5.7;
    }

    const depts = Array.isArray(today.departments) ? today.departments.slice(0, 4) : [];

    const svg = document.getElementById('fig3a-svg');
    if (svg) {
      clearNode(svg);

      svg.appendChild(svgEl('title', { id: 'fig3a-title' }, '일일 토큰 예산 15M 가드레일 및 부서·모델별 막대 차트'));
      svg.appendChild(
        svgEl(
          'desc',
          { id: 'fig3a-desc' },
          `12-04 기준선 ${baseM.toFixed(1)}M 대비 오늘 실측 ${todayM.toFixed(1)}M으로 ${savedPct}% 절감되었습니다.`
        )
      );

      const maxAxisM = Math.max(60, Math.ceil(Math.max(baseM, todayM) / 10) * 10);
      const barLeft = 20;
      const barMaxW = 420;
      const scale = barMaxW / maxAxisM;
      const capX = Math.round(barLeft + softCapM * scale);
      const baseW = Math.round(baseM * scale);
      const todayW = Math.round(todayM * scale);
      const underCapW = Math.min(todayW, Math.round(softCapM * scale));
      const overCapW = Math.max(0, todayW - underCapW);

      // 15M Guardrail
      svg.appendChild(
        svgEl(
          'text',
          {
            x: capX,
            y: 18,
            'text-anchor': 'middle',
            fill: '#D97706',
            'font-family': 'Pretendard Variable, JetBrains Mono, sans-serif',
            'font-size': 11.5,
            'font-weight': 700
          },
          `상한 가드레일 ${softCapM.toFixed(0)}M`
        )
      );
      svg.appendChild(svgEl('line', { x1: capX, y1: 23, x2: capX, y2: 30, stroke: '#D97706', 'stroke-width': 1.5 }));
      svg.appendChild(
        svgEl('line', {
          x1: capX,
          y1: 52,
          x2: capX,
          y2: 85,
          stroke: '#D97706',
          'stroke-width': 1.5,
          'stroke-dasharray': '4 3'
        })
      );
      svg.appendChild(
        svgEl('line', {
          x1: capX,
          y1: 111,
          x2: capX,
          y2: 148,
          stroke: '#D97706',
          'stroke-width': 1.5,
          'stroke-dasharray': '4 3'
        })
      );

      svg.appendChild(svgEl('line', { x1: barLeft, y1: 30, x2: barLeft, y2: 148, stroke: '#14151A', 'stroke-width': 1.25 }));

      // Bar 1: Baseline 12-04
      svg.appendChild(
        svgEl(
          'text',
          {
            x: barLeft + 4,
            y: 45,
            fill: '#545764',
            'paint-order': 'stroke',
            stroke: '#FAF8F4',
            'stroke-width': 5,
            'stroke-linejoin': 'round',
            'font-family': 'Pretendard Variable, sans-serif',
            'font-size': 13.5,
            'font-weight': 600
          },
          '12-04 기준선 (구 3분 폴링)'
        )
      );
      svg.appendChild(svgEl('rect', { x: barLeft, y: 53, width: baseW, height: 26, rx: 2, fill: '#D5CFC4' }));
      svg.appendChild(
        svgEl(
          'text',
          {
            x: barLeft + baseW + 8,
            y: 71,
            fill: '#545764',
            'font-family': 'JetBrains Mono, monospace',
            'font-size': 14,
            'font-weight': 700
          },
          `${baseM.toFixed(1)}M`
        )
      );

      // Bar 2: Today Live
      svg.appendChild(
        svgEl(
          'text',
          {
            x: barLeft + 4,
            y: 104,
            fill: '#14151A',
            'paint-order': 'stroke',
            stroke: '#FAF8F4',
            'stroke-width': 5,
            'stroke-linejoin': 'round',
            'font-family': 'Pretendard Variable, sans-serif',
            'font-size': 13.5,
            'font-weight': 700
          },
          '오늘 실측 (0토큰 이벤트 대기)'
        )
      );
      svg.appendChild(svgEl('rect', { x: barLeft, y: 112, width: underCapW, height: 26, rx: 2, fill: '#14151A' }));
      if (overCapW > 0) {
        svg.appendChild(svgEl('rect', { x: barLeft + underCapW, y: 112, width: overCapW, height: 26, rx: 2, fill: '#E5392D' }));
      }
      const valX = barLeft + todayW + 10;
      svg.appendChild(
        svgEl(
          'text',
          {
            x: valX,
            y: 130,
            fill: '#14151A',
            'font-family': 'JetBrains Mono, monospace',
            'font-size': 15,
            'font-weight': 700
          },
          `${todayM.toFixed(1)}M`
        )
      );
      const badgeX = Math.min(436, valX + 64);
      svg.appendChild(
        svgEl('rect', {
          x: badgeX,
          y: 114,
          width: 84,
          height: 22,
          rx: 2,
          fill: '#EDF9F0',
          stroke: '#16A34A',
          'stroke-width': 1
        })
      );
      svg.appendChild(
        svgEl(
          'text',
          {
            x: badgeX + 42,
            y: 129,
            'text-anchor': 'middle',
            fill: '#15803D',
            'font-family': 'JetBrains Mono, Pretendard Variable, sans-serif',
            'font-size': 11.5,
            'font-weight': 700
          },
          `−${savedPct}% 절감`
        )
      );

      // Axis ticks
      svg.appendChild(svgEl('line', { x1: barLeft, y1: 148, x2: barLeft + barMaxW, y2: 148, stroke: '#C5BFB2', 'stroke-width': 1 }));
      [0, 15, 30, 45, 60].forEach((tickM) => {
        if (tickM > maxAxisM) return;
        const tx = barLeft + tickM * scale;
        const anchor = tickM === 0 ? 'start' : tickM === maxAxisM ? 'end' : 'middle';
        svg.appendChild(
          svgEl(
            'text',
            {
              x: tx,
              y: 162,
              'text-anchor': anchor,
              fill: tickM === Math.round(softCapM) ? '#D97706' : '#545764',
              'font-family': 'JetBrains Mono, monospace',
              'font-size': 11,
              'font-weight': tickM === Math.round(softCapM) ? 700 : 400
            },
            `${tickM}M`
          )
        );
      });

      // Divider 1
      svg.appendChild(svgEl('line', { x1: 20, y1: 176, x2: 520, y2: 176, stroke: '#DDD8CE', 'stroke-width': 1 }));

      // Model Stacked Bar
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 20,
            y: 194,
            fill: '#14151A',
            'font-family': 'Pretendard Variable, sans-serif',
            'font-size': 12.5,
            'font-weight': 700
          },
          '오늘 모델별 토큰 비중'
        )
      );

      const stackTotalW = 500;
      const totalP = Math.max(1, neonPct + carbonPct + otherPct);
      const wNeon = (neonPct / totalP) * stackTotalW;
      const wCarbon = (carbonPct / totalP) * stackTotalW;
      const wOther = Math.max(0, stackTotalW - wNeon - wCarbon);

      svg.appendChild(svgEl('rect', { x: 20, y: 202, width: wNeon, height: 18, rx: 2, fill: '#14151A' }));
      svg.appendChild(svgEl('rect', { x: 20 + wNeon, y: 202, width: wCarbon, height: 18, fill: '#1D4ED8' }));
      svg.appendChild(svgEl('rect', { x: 20 + wNeon + wCarbon, y: 202, width: wOther, height: 18, rx: 2, fill: '#B8B1A4' }));

      const legends = [
        { x: 20, color: '#14151A', label: `Neon XHigh ${neonPct.toFixed(1)}%` },
        { x: 198, color: '#1D4ED8', label: `Carbon High ${carbonPct.toFixed(1)}%` },
        { x: 382, color: '#B8B1A4', label: `기타 ${otherPct.toFixed(1)}%` }
      ];
      legends.forEach((leg) => {
        svg.appendChild(svgEl('rect', { x: leg.x, y: 230, width: 9, height: 9, rx: 1, fill: leg.color }));
        svg.appendChild(
          svgEl(
            'text',
            {
              x: leg.x + 15,
              y: 239,
              fill: '#14151A',
              'font-family': 'JetBrains Mono, Pretendard Variable, sans-serif',
              'font-size': 11.5,
              'font-weight': 600
            },
            leg.label
          )
        );
      });

      // Divider 2: Department / Group Breakdown Bar Chart
      svg.appendChild(svgEl('line', { x1: 20, y1: 252, x2: 520, y2: 252, stroke: '#DDD8CE', 'stroke-width': 1 }));
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 20,
            y: 270,
            fill: '#14151A',
            'font-family': 'Pretendard Variable, sans-serif',
            'font-size': 12.5,
            'font-weight': 700
          },
          '부서·세션 그룹별 토큰 소비 TOP 4'
        )
      );

      if (depts.length > 0) {
        const deptLeft = 128;
        const deptMaxW = 264;
        const maxDeptM = Math.max(
          1,
          ...depts.map((d) => parseTokenMillions(d.total))
        );
        svg.appendChild(svgEl('line', { x1: deptLeft, y1: 278, x2: deptLeft, y2: 368, stroke: '#14151A', 'stroke-width': 1.25 }));

        depts.forEach((d, idx) => {
          const y = 282 + idx * 22;
          const dm = parseTokenMillions(d.total);
          const bw = Math.max(6, Math.round((dm / maxDeptM) * deptMaxW));
          const rawName = String(d.name || '');
          const shortName = rawName.length > 10 ? `${rawName.slice(0, 9)}…` : rawName;
          const barColor = idx === 0 ? '#E5392D' : idx === 1 ? '#14151A' : idx === 2 ? '#1D4ED8' : '#8A8478';

          svg.appendChild(
            svgEl(
              'text',
              {
                x: 20,
                y: y + 12,
                fill: idx === 0 ? '#14151A' : '#545764',
                'font-family': 'Pretendard Variable, sans-serif',
                'font-size': 12,
                'font-weight': idx === 0 ? 700 : 600
              },
              shortName
            )
          );
          svg.appendChild(svgEl('rect', { x: deptLeft, y: y + 1, width: bw, height: 14, rx: 2, fill: barColor }));
          svg.appendChild(
            svgEl(
              'text',
              {
                x: deptLeft + bw + 8,
                y: y + 12,
                fill: idx === 0 ? '#E5392D' : '#14151A',
                'font-family': 'JetBrains Mono, monospace',
                'font-size': 11.5,
                'font-weight': 700
              },
              `${d.total || ''} · ${d.share || ''}`
            )
          );
        });
      }
    }

    // Hydrate Mobile Fig 3A HTML Bar Chart (<= 720px)
    const mobile3a = document.getElementById('fig3a-mobile');
    if (mobile3a) {
      clearNode(mobile3a);
      const stack = el('div', { className: 'mchart-stack' });
      const maxAxisM = Math.max(60, Math.ceil(Math.max(baseM, todayM) / 10) * 10);
      const capPct = Math.min(95, (softCapM / maxAxisM) * 100);
      const basePct = Math.min(100, (baseM / maxAxisM) * 100);
      const underPct = Math.min(100, (Math.min(todayM, softCapM) / maxAxisM) * 100);
      const overPct = Math.max(0, Math.min(100 - underPct, ((todayM - softCapM) / maxAxisM) * 100));

      const banner = el('div', { className: 'mchart-cap-banner' });
      banner.append(
        el('span', { className: 'mono' }, `0-baseline (최대 ${maxAxisM}M)`),
        el('span', { className: 'mchart-cap-tag mono' }, `${softCapM.toFixed(0)}M 상한 가드레일`)
      );
      stack.appendChild(banner);

      // Row 1: Baseline
      const r1 = el('div', { className: 'mchart-row' });
      const r1Head = el('div', { className: 'mchart-row-head' });
      r1Head.append(
        el('span', { className: 'mchart-label is-dim' }, '12-04 기준선 (구 3분 폴링)'),
        el('span', { className: 'mchart-val is-dim mono' }, `${baseM.toFixed(1)}M`)
      );
      const r1Track = el('div', { className: 'mchart-track is-tall' });
      const r1Bar = el('div', { className: 'mchart-bar is-muted' });
      r1Bar.style.width = `${basePct.toFixed(1)}%`;
      const r1Cap = el('span', { className: 'mchart-cap-line' });
      r1Cap.style.left = `${capPct.toFixed(1)}%`;
      r1Track.append(r1Bar, r1Cap);
      r1.append(r1Head, r1Track);
      stack.appendChild(r1);

      // Row 2: Today
      const r2 = el('div', { className: 'mchart-row' });
      const r2Head = el('div', { className: 'mchart-row-head' });
      const r2Vals = el('span', { className: 'mchart-val-group' });
      r2Vals.append(
        el('span', { className: 'mchart-val mono' }, `${todayM.toFixed(1)}M`),
        el('span', { className: 'mchart-pill is-emerald mono' }, `−${savedPct}% 절감`)
      );
      r2Head.append(el('span', { className: 'mchart-label' }, '오늘 실측 (0토큰 이벤트 대기)'), r2Vals);
      const r2Track = el('div', { className: 'mchart-track is-tall' });
      const r2Under = el('div', { className: 'mchart-bar is-ink' });
      r2Under.style.width = `${underPct.toFixed(1)}%`;
      r2Track.appendChild(r2Under);
      if (overPct > 0) {
        const r2Over = el('div', { className: 'mchart-bar is-vermilion' });
        r2Over.style.width = `${overPct.toFixed(1)}%`;
        r2Track.appendChild(r2Over);
      }
      const r2Cap = el('span', { className: 'mchart-cap-line' });
      r2Cap.style.left = `${capPct.toFixed(1)}%`;
      r2Track.appendChild(r2Cap);
      r2.append(r2Head, r2Track);
      stack.appendChild(r2);

      const axis = el('div', { className: 'mchart-axis mono' });
      axis.append(
        el('span', {}, '0M'),
        el('span', { className: 'mchart-axis-cap' }, `${softCapM.toFixed(0)}M 캡`),
        el('span', {}, `${Math.round(maxAxisM / 2)}M`),
        el('span', {}, `${maxAxisM}M`)
      );
      stack.appendChild(axis);
      stack.appendChild(el('hr', { className: 'mchart-divider' }));

      // Model stacked bar
      const totalP = Math.max(1, neonPct + carbonPct + otherPct);
      const mRow = el('div', { className: 'mchart-row' });
      mRow.appendChild(el('span', { className: 'mchart-label' }, '오늘 모델별 토큰 비중'));
      const stacked = el('div', { className: 'mchart-stacked' });
      const sNeon = el('div', { className: 'mchart-bar is-ink' });
      sNeon.style.width = `${((neonPct / totalP) * 100).toFixed(1)}%`;
      const sCarbon = el('div', { className: 'mchart-bar is-cobalt' });
      sCarbon.style.width = `${((carbonPct / totalP) * 100).toFixed(1)}%`;
      const sOther = el('div', { className: 'mchart-bar is-muted' });
      sOther.style.width = `${((otherPct / totalP) * 100).toFixed(1)}%`;
      stacked.append(sNeon, sCarbon, sOther);

      const legWrap = el('div', { className: 'mchart-legend mono' });
      [
        ['is-ink', `Neon XHigh ${neonPct.toFixed(1)}%`],
        ['is-cobalt', `Carbon High ${carbonPct.toFixed(1)}%`],
        ['is-muted', `기타 ${otherPct.toFixed(1)}%`]
      ].forEach(([cls, text]) => {
        const item = el('span', { className: 'mchart-legend-item' });
        item.append(el('span', { className: `mchart-swatch ${cls}` }), document.createTextNode(text));
        legWrap.appendChild(item);
      });
      mRow.append(stacked, legWrap);
      stack.appendChild(mRow);

      // Dept Breakdown on Mobile
      if (depts.length > 0) {
        stack.appendChild(el('hr', { className: 'mchart-divider' }));
        stack.appendChild(el('span', { className: 'mchart-label' }, '부서·세션 그룹별 토큰 소비 TOP 4'));
        const maxDeptM = Math.max(1, ...depts.map((d) => parseTokenMillions(d.total)));
        depts.forEach((d, idx) => {
          const dm = parseTokenMillions(d.total);
          const pctW = Math.max(4, Math.min(100, (dm / maxDeptM) * 100));
          const dRow = el('div', { className: 'mchart-row' });
          const dHead = el('div', { className: 'mchart-row-head' });
          dHead.append(
            el('span', { className: `mchart-label${idx === 0 ? ' is-focal' : ''}` }, d.name || ''),
            el('span', { className: `mchart-val mono${idx === 0 ? ' is-focal' : ''}` }, `${d.total || ''} · ${d.share || ''}`)
          );
          const dTrack = el('div', { className: 'mchart-track' });
          const dBar = el('div', {
            className: `mchart-bar ${idx === 0 ? 'is-vermilion' : idx === 1 ? 'is-ink' : idx === 2 ? 'is-cobalt' : 'is-muted'}`
          });
          dBar.style.width = `${pctW.toFixed(1)}%`;
          dTrack.appendChild(dBar);
          dRow.append(dHead, dTrack);
          stack.appendChild(dRow);
        });
      }

      mobile3a.appendChild(stack);
    }
  }

  function renderFig3BTimeProfiler(studioLive) {
    const tp = studioLive && studioLive.time_profiler;
    if (!tp || !Array.isArray(tp.categories)) return;

    const dateMeta = document.getElementById('telemetry-date-meta');
    if (dateMeta && tp.label) {
      dateMeta.textContent = `${tp.label} 실측 · 0-baseline`;
    }

    const sorted = tp.categories.slice().sort((a, b) => (Number(b.seconds) || 0) - (Number(a.seconds) || 0));
    const topTool = (tp.primary_bottleneck && tp.primary_bottleneck.tool_category) || 'QA 검증';
    const topToolPct = (tp.primary_bottleneck && tp.primary_bottleneck.tool_share_pct) || 14.4;
    const topToolMin = (tp.primary_bottleneck && tp.primary_bottleneck.tool_minutes) || 69.0;
    const activeHours = ((Number(tp.total_active_min) || 478.9) / 60).toFixed(2);
    const idleHours = ((Number(tp.excluded_idle_min) || 341.2) / 60).toFixed(2);

    const metaEl = document.getElementById('fig3b-meta');
    if (metaEl) {
      metaEl.textContent = `활성 ${activeHours}h · ${tp.active_conversations || 28}세션 · 비-LLM 1위 ${topTool}`;
    }

    const capEl = document.getElementById('fig3b-caption');
    if (capEl) {
      capEl.textContent = `비-LLM 영역의 최우선 병목은 ${topTool}(${formatDurationCompact(topToolMin * 60)} · ${topToolPct}%)이며, 이벤트 대기 ${idleHours}h는 토큰을 소모하지 않습니다.`;
    }

    const activeSec = Math.max(1, Number(tp.total_active_sec) || 28735);
    const idleSec = Math.max(0, Number(tp.excluded_idle_sec) || 20471);

    const svg = document.getElementById('fig3b-svg');
    if (svg) {
      clearNode(svg);

      svg.appendChild(svgEl('title', { id: 'fig3b-title' }, '스텝별 활성 시간 및 병목 프로파일러 차트'));
      svg.appendChild(
        svgEl(
          'desc',
          { id: 'fig3b-desc' },
          `총 활성 시간 ${activeHours}시간 중 비-LLM 1위 병목은 ${topTool}(${topToolPct}%)이며 제외된 0토큰 이벤트 대기는 ${idleHours}시간입니다.`
        )
      );

      const defs = svgEl('defs');
      const pat = svgEl('pattern', {
        id: 'hatch-idle',
        width: 6,
        height: 6,
        patternTransform: 'rotate(45 0 0)',
        patternUnits: 'userSpaceOnUse'
      });
      pat.appendChild(svgEl('line', { x1: 0, y1: 0, x2: 0, y2: 6, stroke: '#B5AFA2', 'stroke-width': 1.5 }));
      defs.appendChild(pat);
      svg.appendChild(defs);

      svg.appendChild(
        svgEl(
          'text',
          {
            x: 16,
            y: 18,
            fill: '#545764',
            'font-family': 'JetBrains Mono, Pretendard Variable, sans-serif',
            'font-size': 11.5
          },
          '카테고리별 활성 비중 (0-baseline)'
        )
      );

      const barLeft = 116;
      const scale = 3.0;
      svg.appendChild(svgEl('line', { x1: barLeft, y1: 26, x2: barLeft, y2: 196, stroke: '#14151A', 'stroke-width': 1.25 }));

      const colorForCategory = (name) => {
        if (name === topTool) return { bar: '#E5392D', text: '#E5392D', bold: true };
        if (name.includes('LLM')) return { bar: '#14151A', text: '#14151A', bold: true };
        if (name.includes('3D')) return { bar: '#1D4ED8', text: '#1D4ED8', bold: true };
        if (name.includes('빌드')) return { bar: '#16A34A', text: '#15803D', bold: true };
        return { bar: '#A8A295', text: '#545764', bold: false };
      };

      sorted.slice(0, 5).forEach((cat, idx) => {
        const y = 32 + idx * 34;
        const pct = Number(cat.share_pct) || 0;
        const barW = Math.max(6, Math.round(pct * scale * 10) / 10);
        const style = colorForCategory(cat.name || '');
        const isFocal = cat.name === topTool;

        svg.appendChild(
          svgEl(
            'text',
            {
              x: 16,
              y: y + 15,
              fill: isFocal ? '#E5392D' : '#14151A',
              'font-family': 'Pretendard Variable, sans-serif',
              'font-size': 13.5,
              'font-weight': isFocal ? 700 : 600
            },
            cat.name || ''
          )
        );
        svg.appendChild(svgEl('rect', { x: barLeft, y, width: barW, height: 21, rx: 2, fill: style.bar }));

        const valText = `${formatDurationCompact(cat.seconds)} · ${pct.toFixed(1)}%`;
        const valX = barLeft + barW + 9;
        svg.appendChild(
          svgEl(
            'text',
            {
              x: valX,
              y: y + 15,
              fill: style.text,
              'font-family': 'JetBrains Mono, monospace',
              'font-size': 13,
              'font-weight': style.bold ? 700 : 600
            },
            valText
          )
        );

        if (isFocal) {
          const calloutX = Math.min(380, valX + 114);
          svg.appendChild(
            svgEl('rect', {
              x: calloutX,
              y: y - 1,
              width: 144,
              height: 22,
              rx: 2,
              fill: '#FFF1F0',
              stroke: '#E5392D',
              'stroke-width': 1
            })
          );
          svg.appendChild(
            svgEl(
              'text',
              {
                x: calloutX + 72,
                y: y + 14,
                'text-anchor': 'middle',
                fill: '#E5392D',
                'font-family': 'Pretendard Variable, sans-serif',
                'font-size': 11.5,
                'font-weight': 700
              },
              '← 비-LLM 1위 병목'
            )
          );
        }
      });

      svg.appendChild(
        svgEl('line', {
          x1: 16,
          y1: 206,
          x2: 524,
          y2: 206,
          stroke: '#DDD8CE',
          'stroke-width': 1,
          'stroke-dasharray': '4 3'
        })
      );
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 16,
            y: 230,
            fill: '#545764',
            'font-family': 'Pretendard Variable, sans-serif',
            'font-size': 12.5,
            'font-weight': 700
          },
          '제외된 대기'
        )
      );
      svg.appendChild(
        svgEl(
          'text',
          {
            x: 16,
            y: 246,
            fill: '#545764',
            'font-family': 'JetBrains Mono, Pretendard Variable, sans-serif',
            'font-size': 10.5
          },
          '0토큰 이벤트'
        )
      );
      const idleBarW = Math.min(210, Math.max(36, Math.round((idleSec / activeSec) * 240)));
      svg.appendChild(
        svgEl('rect', {
          x: barLeft,
          y: 218,
          width: idleBarW,
          height: 24,
          rx: 2,
          fill: 'url(#hatch-idle)',
          stroke: '#C5BFB2',
          'stroke-width': 1
        })
      );
      svg.appendChild(
        svgEl(
          'text',
          {
            x: barLeft + idleBarW + 10,
            y: 235,
            fill: '#545764',
            'font-family': 'JetBrains Mono, Pretendard Variable, sans-serif',
            'font-size': 12.5,
            'font-weight': 700
          },
          `${idleHours}h · 토큰 0 소모`
        )
      );
    }

    const mobile3b = document.getElementById('fig3b-mobile');
    if (mobile3b) {
      clearNode(mobile3b);
      const stack = el('div', { className: 'mchart-stack' });
      const maxPctScale = Math.max(80, Math.ceil((Number(sorted[0] && sorted[0].share_pct) || 75) / 10) * 10);

      const barClassFor = (name) => {
        if (name === topTool) return { bar: 'is-vermilion', val: 'is-focal', label: 'is-focal' };
        if (name.includes('LLM')) return { bar: 'is-ink', val: '', label: '' };
        if (name.includes('3D')) return { bar: 'is-cobalt', val: 'is-cobalt', label: '' };
        if (name.includes('빌드')) return { bar: 'is-emerald', val: 'is-emerald', label: '' };
        return { bar: 'is-muted', val: 'is-dim', label: 'is-dim' };
      };

      sorted.slice(0, 5).forEach((cat) => {
        const name = cat.name || '';
        const pct = Number(cat.share_pct) || 0;
        const cls = barClassFor(name);
        const isFocal = name === topTool;

        const row = el('div', { className: 'mchart-row' });
        const head = el('div', { className: 'mchart-row-head' });

        if (isFocal) {
          const leftGrp = el('span', { className: 'mchart-val-group' });
          leftGrp.append(
            el('span', { className: `mchart-label ${cls.label}` }, name),
            el('span', { className: 'mchart-pill is-vermilion' }, '비-LLM 1위 병목')
          );
          head.appendChild(leftGrp);
        } else {
          head.appendChild(el('span', { className: `mchart-label ${cls.label}` }, name));
        }

        head.appendChild(
          el('span', { className: `mchart-val mono ${cls.val}` }, `${formatDurationCompact(cat.seconds)} · ${pct.toFixed(1)}%`)
        );

        const track = el('div', { className: 'mchart-track' });
        const bar = el('div', { className: `mchart-bar ${cls.bar}` });
        const widthPct = Math.max(3, Math.min(100, (pct / maxPctScale) * 100));
        bar.style.width = `${widthPct.toFixed(1)}%`;
        track.appendChild(bar);

        row.append(head, track);
        stack.appendChild(row);
      });

      stack.appendChild(el('hr', { className: 'mchart-divider' }));

      const idleRow = el('div', { className: 'mchart-row' });
      const idleHead = el('div', { className: 'mchart-row-head' });
      idleHead.append(
        el('span', { className: 'mchart-label is-dim' }, '제외된 0토큰 이벤트 대기'),
        el('span', { className: 'mchart-val is-dim mono' }, `${idleHours}h · 토큰 0 소모`)
      );
      const idleTrack = el('div', { className: 'mchart-track' });
      const idleBar = el('div', { className: 'mchart-bar is-hatched' });
      const idlePct = Math.max(15, Math.min(100, (idleSec / activeSec) * 100));
      idleBar.style.width = `${idlePct.toFixed(1)}%`;
      idleTrack.appendChild(idleBar);
      idleRow.append(idleHead, idleTrack);
      stack.appendChild(idleRow);

      mobile3b.appendChild(stack);
    }
  }

  function renderTelemetryDrawer(studioLive) {
    const deptTbody = document.getElementById('token-dept-tbody');
    const depts =
      studioLive &&
      studioLive.token_ledger_today &&
      Array.isArray(studioLive.token_ledger_today.departments)
        ? studioLive.token_ledger_today.departments
        : [];
    if (deptTbody && depts.length > 0) {
      clearNode(deptTbody);
      depts.forEach((d) => {
        const tr = el('tr');
        tr.append(
          el('td', {}, d.name || ''),
          el('td', { className: 'num' }, d.total || ''),
          el('td', { className: 'num' }, d.share || ''),
          el('td', { className: 'num' }, String(d.calls || 0)),
          el('td', { className: 'mono' }, d.primary_model || '')
        );
        deptTbody.appendChild(tr);
      });
    }

    const topTbody = document.getElementById('top-bottlenecks-tbody');
    const tops =
      studioLive &&
      studioLive.time_profiler &&
      Array.isArray(studioLive.time_profiler.top_bottlenecks)
        ? studioLive.time_profiler.top_bottlenecks
        : [];
    if (topTbody && tops.length > 0) {
      clearNode(topTbody);
      tops.slice(0, 5).forEach((item, idx) => {
        const tr = el('tr');
        const tdCat = el('td');
        const isQa = String(item.category || '').includes('QA');
        tdCat.appendChild(
          el('span', { className: `status-pill ${isQa ? 'is-vermilion' : 'is-hold'}` }, item.category || '')
        );
        tr.append(
          el('td', { className: 'mono' }, `#${idx + 1}`),
          el('td', { className: 'num' }, formatMinSec(item.duration_sec)),
          tdCat,
          el('td', { className: 'mono' }, item.conversation_id || ''),
          el('td', {}, item.label || '')
        );
        topTbody.appendChild(tr);
      });
    }
  }

  /* ---------- Lightweight Idea Inbox (Closed Drawer, Lazy Sync) ---------- */

  function setupIdeaInbox() {
    const drawer = document.getElementById('idea-inbox-drawer');
    const form = document.getElementById('idea-inbox-form');
    const authorInput = document.getElementById('idea-author-input');
    const authorChips = Array.from(document.querySelectorAll('#inbox-author-chips .chip-btn'));
    const categoryChips = Array.from(document.querySelectorAll('#inbox-category-chips .chip-btn'));
    const textInput = document.getElementById('idea-text-input');
    const feedbackEl = document.getElementById('idea-form-feedback');
    const statusEl = document.getElementById('inbox-sync-status');
    const refreshBtn = document.getElementById('inbox-refresh-btn');
    const listEl = document.getElementById('idea-list');
    if (!form || !listEl) return;

    const resolveApiBase = () => {
      try {
        const override = (new URLSearchParams(window.location.search || '').get('idea_api') || '').trim();
        if (override && /^https?:\/\//i.test(override)) return override.replace(/\/+$/, '');
      } catch (_err) {
        // ignore
      }
      return IDEA_API_DEFAULT;
    };

    const apiEndpoint = `${resolveApiBase()}/api/ideas`;
    let selectedCategory = '밸런스';
    let ideas = [];
    let syncedOnce = false;

    const loadLocal = () => {
      try {
        const raw = window.localStorage.getItem(IDEAS_STORAGE_KEY);
        const parsed = raw ? JSON.parse(raw) : [];
        return Array.isArray(parsed) ? parsed : [];
      } catch (_err) {
        return [];
      }
    };

    const saveLocal = (items) => {
      try {
        window.localStorage.setItem(IDEAS_STORAGE_KEY, JSON.stringify(items.slice(0, 80)));
      } catch (_err) {
        // ignore
      }
    };

    const setFeedback = (tone, msg) => {
      if (!feedbackEl) return;
      feedbackEl.classList.remove('is-ok', 'is-warn', 'is-err');
      if (tone) feedbackEl.classList.add(`is-${tone}`);
      feedbackEl.textContent = msg;
    };

    const renderList = () => {
      clearNode(listEl);
      if (ideas.length === 0) {
        const empty = el('li', { className: 'idea-item' });
        empty.appendChild(el('p', { className: 'idea-item-text' }, '아직 등록된 메모가 없습니다. 첫 아이디어를 남겨보세요.'));
        listEl.appendChild(empty);
        return;
      }
      ideas.slice(0, 12).forEach((item) => {
        const li = el('li', { className: 'idea-item' });
        const meta = el('div', { className: 'idea-item-meta mono' });
        meta.append(
          el('strong', {}, item.author || '익명'),
          document.createTextNode(' · '),
          el('span', {}, item.category || '일반'),
          document.createTextNode(' · '),
          el('span', {}, item.created_kst || formatKstFull(item.created_at))
        );
        if (item.pendingSync) {
          meta.appendChild(el('span', { className: 'status-pill is-p1' }, '로컬 저장'));
        }
        li.append(meta, el('p', { className: 'idea-item-text' }, item.text || ''));
        listEl.appendChild(li);
      });
    };

    const fetchWithTimeout = async (url, options = {}, timeoutMs = 12000) => {
      const controller = new AbortController();
      const timer = window.setTimeout(() => controller.abort(), timeoutMs);
      try {
        return await fetch(url, { ...options, signal: controller.signal });
      } finally {
        window.clearTimeout(timer);
      }
    };

    const syncIdeas = async () => {
      if (statusEl) statusEl.textContent = '공유 서버 동기화 중...';
      try {
        const res = await fetchWithTimeout(apiEndpoint, { cache: 'no-store' }, 12000);
        if (!res.ok) throw new Error(`HTTP ${res.status}`);
        const data = await res.json();
        if (!data || data.ok !== true || !Array.isArray(data.ideas)) throw new Error('Invalid payload');
        const pending = ideas.filter((i) => i.pendingSync);
        ideas = pending.concat(data.ideas.map((i) => ({ ...i, pendingSync: false })));
        saveLocal(ideas);
        renderList();
        if (statusEl) statusEl.textContent = `실시간 연결됨 (${ideas.length}건)`;
      } catch (_err) {
        ideas = loadLocal();
        renderList();
        if (statusEl) statusEl.textContent = `오프라인 로컬 모드 (${ideas.length}건)`;
      }
    };

    try {
      const savedAuthor = window.localStorage.getItem(AUTHOR_STORAGE_KEY);
      if (savedAuthor && authorInput) authorInput.value = savedAuthor;
    } catch (_err) {
      // ignore
    }

    const syncAuthorChips = () => {
      const cur = authorInput ? authorInput.value.trim() : '';
      authorChips.forEach((btn) => {
        btn.classList.toggle('is-selected', (btn.getAttribute('data-author') || '') === cur);
      });
      try {
        if (cur) window.localStorage.setItem(AUTHOR_STORAGE_KEY, cur);
      } catch (_err) {
        // ignore
      }
    };

    authorChips.forEach((btn) => {
      btn.addEventListener('click', () => {
        if (authorInput) authorInput.value = btn.getAttribute('data-author') || '';
        syncAuthorChips();
      });
    });
    if (authorInput) authorInput.addEventListener('input', syncAuthorChips);
    syncAuthorChips();

    categoryChips.forEach((btn) => {
      btn.addEventListener('click', () => {
        selectedCategory = btn.getAttribute('data-category') || '밸런스';
        categoryChips.forEach((c) => c.classList.toggle('is-selected', c === btn));
      });
    });

    if (textInput) {
      textInput.addEventListener('keydown', (ev) => {
        if ((ev.ctrlKey || ev.metaKey) && ev.key === 'Enter') {
          ev.preventDefault();
          form.requestSubmit();
        }
      });
    }

    if (refreshBtn) {
      refreshBtn.addEventListener('click', () => {
        syncedOnce = true;
        syncIdeas();
      });
    }

    if (drawer) {
      drawer.addEventListener('toggle', () => {
        if (drawer.open && !syncedOnce) {
          syncedOnce = true;
          ideas = loadLocal();
          renderList();
          syncIdeas();
        }
      });
    }

    form.addEventListener('submit', async (ev) => {
      ev.preventDefault();
      const author = (authorInput && authorInput.value.trim()) || '익명';
      const text = (textInput && textInput.value.trim()) || '';
      if (!text) {
        setFeedback('err', '내용을 입력해주세요.');
        return;
      }

      const localEntry = {
        id: `local-${Date.now()}`,
        author,
        category: selectedCategory,
        text,
        created_at: new Date().toISOString(),
        created_kst: formatKstFull(new Date().toISOString()),
        pendingSync: true
      };

      setFeedback('', '전송 중...');
      try {
        const res = await fetchWithTimeout(
          apiEndpoint,
          {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ author, category: selectedCategory, text })
          },
          12000
        );
        if (!res.ok) throw new Error(`HTTP ${res.status}`);
        const payload = await res.json();
        const saved =
          payload && payload.idea ? { ...payload.idea, pendingSync: false } : { ...localEntry, pendingSync: false };
        ideas = [saved].concat(ideas.filter((i) => i.id !== saved.id));
        saveLocal(ideas);
        renderList();
        if (textInput) textInput.value = '';
        setFeedback('ok', '공유 서버에 접수되었습니다.');
        if (statusEl) statusEl.textContent = `실시간 연결됨 (${ideas.length}건)`;
      } catch (_err) {
        ideas = [localEntry].concat(ideas);
        saveLocal(ideas);
        renderList();
        if (textInput) textInput.value = '';
        setFeedback('warn', '서버 미응답 — 브라우저 로컬에 안전 저장했습니다.');
      }
    });
  }

  /* ---------- Page-Aware Bootstrap ---------- */

  async function init() {
    if (PAGE === 'org') {
      setupLivingOffice();
      setupIdeaInbox();
      const results = await Promise.allSettled([
        fetchJsonSafe(DATA_URLS.studioLive),
        fetchJsonSafe(DATA_URLS.gitSnapshot),
        fetchJsonSafe(DATA_URLS.deliveries),
        fetchJsonSafe(DATA_URLS.moduleMap)
      ]);
      const studioLive = results[0].status === 'fulfilled' ? results[0].value : null;
      const gitSnapshot = results[1].status === 'fulfilled' ? results[1].value : null;
      const deliveries = results[2].status === 'fulfilled' ? results[2].value : null;
      const moduleMap = results[3].status === 'fulfilled' ? results[3].value : null;

      if (studioLive || gitSnapshot || moduleMap) {
        hydrateMastheadAndKpis(studioLive, gitSnapshot, moduleMap);
      }
      if (gitSnapshot || studioLive) {
        renderFig1Pipeline(gitSnapshot, studioLive);
      }
      if (gitSnapshot || deliveries) {
        renderGitAndDeliveriesDrawers(gitSnapshot, deliveries);
      }
      if (studioLive) {
        renderHandoffLogs(studioLive);
      }
      return;
    }

    if (PAGE === 'modules') {
      setupCompareVideos();
      const results = await Promise.allSettled([
        fetchJsonSafe(DATA_URLS.moduleMap),
        fetchJsonSafe(DATA_URLS.roadmap),
        fetchJsonSafe(DATA_URLS.sfxAudition),
        fetchJsonSafe(DATA_URLS.reelsShowcase),
        fetchJsonSafe(DATA_URLS.studioLive),
        fetchJsonSafe(DATA_URLS.gitSnapshot)
      ]);
      const moduleMap = results[0].status === 'fulfilled' ? results[0].value : null;
      const roadmap = results[1].status === 'fulfilled' ? results[1].value : null;
      const sfxAudition = results[2].status === 'fulfilled' ? results[2].value : null;
      const reelsShowcase = results[3].status === 'fulfilled' ? results[3].value : null;
      const studioLive = results[4].status === 'fulfilled' ? results[4].value : null;
      const gitSnapshot = results[5].status === 'fulfilled' ? results[5].value : null;

      setupSfxAudition(sfxAudition);
      setupReelsScreening(reelsShowcase);
      if (studioLive || gitSnapshot || moduleMap) {
        hydrateMastheadAndKpis(studioLive, gitSnapshot, moduleMap);
      }
      if (moduleMap || roadmap) {
        renderFig2ModuleMap(moduleMap, roadmap, studioLive);
      }
      return;
    }

    if (PAGE === 'telemetry') {
      const results = await Promise.allSettled([
        fetchJsonSafe(DATA_URLS.studioLive),
        fetchJsonSafe(DATA_URLS.gitSnapshot),
        fetchJsonSafe(DATA_URLS.deliveries)
      ]);
      const studioLive = results[0].status === 'fulfilled' ? results[0].value : null;
      const gitSnapshot = results[1].status === 'fulfilled' ? results[1].value : null;
      const deliveries = results[2].status === 'fulfilled' ? results[2].value : null;

      if (studioLive || gitSnapshot) {
        hydrateMastheadAndKpis(studioLive, gitSnapshot, null);
      }
      if (studioLive) {
        renderFig3ATokenLedger(studioLive);
        renderFig3BTimeProfiler(studioLive);
        renderTelemetryDrawer(studioLive);
      }
      if (deliveries) {
        renderGitAndDeliveriesDrawers(null, deliveries);
      }
      window.addEventListener('hashchange', () => {
        if (window.location.hash === '#deliveries') {
          const delDrawer = document.getElementById('deliveries');
          if (delDrawer && delDrawer.tagName === 'DETAILS') delDrawer.open = true;
        }
      });
    }
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }
})();
