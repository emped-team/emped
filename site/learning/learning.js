(() => {
  'use strict';

  const READ_STORAGE_KEY = 'emped_learning_read_v1';

  const LEGACY_ROOT_ASSETS = new Set([
    'analogy_contact_physics.webp',
    'analogy_ep01_pillars.webp',
    'analogy_fsm_watchdog.webp',
    'analogy_house_wiring.webp',
    'analogy_input_buffer.webp',
    'analogy_kitchen_boards.webp',
    'analogy_mart_24lanes.webp',
    'analogy_rollback_catch.webp',
    'fig_ax01_metrics.svg',
    'fig_frame_3beat.svg',
    'fig_fsm_watchdog_flow.svg',
    'fig_latency_before_after.svg',
    'fig_pnn_architecture.svg',
    'fig_pnn_before_after.svg',
    'fig_rollback_timeline.svg',
  ]);

  const DEFAULT_TRACKS = {
    gamedev: {
      id: 'gamedev',
      label: 'Track 2 · HeroCraft 게임공학 (Game Engineering)',
      icon: '02',
      description:
        'Step 1 뼈대부터 Step 6 QA·스튜디오 운영까지, 비전공 대표님이 책 넘기듯 차례로 읽는 HeroCraft 게임공학 입문서예요.',
      stages: [
        { stage: 1, code: 'Step 1', title: '뼈대 · 리깅', desc: '씬 · 53본 리깅 · 히트박스 · 3박자 프레임' },
        { stage: 2, code: 'Step 2', title: '손맛 · 상태머신', desc: '상태머신 · 입력 버퍼 · 워치독 · 타격감' },
        { stage: 3, code: 'Step 3', title: '콤보 · VV 탈출', desc: '단일 파이터 · 바운드 · 스크류 · VV 탈출 · IPS' },
        { stage: 4, code: 'Step 4', title: 'PC Forward+ · 65K 아바타', desc: 'Direct3D12 · SSAO · 4096px 그림자 · 모듈형 아바타' },
        { stage: 5, code: 'Step 5', title: '네트워크 · 서울 8.9ms', desc: '핑 · 서울 릴레이 · 예측 · 보간 · 롤백' },
        { stage: 6, code: 'Step 6', title: 'QA · 리타게팅 · 훅', desc: '병렬 QA · 캐시 버스팅 · 리타게팅 · Pre-Flight 훅' },
      ],
    },
    'ai-harness': {
      id: 'ai-harness',
      label: 'Track 1 · AI 에이전트 아키텍처 & 하네스 (Agent Systems)',
      icon: '01',
      description:
        'Ch.0 총론 리뷰 논문을 시작으로 LLM 원리, Rule·Skill·MCP·Hook 4계층, 그리고 4+1 실전 트랙과 독립 감사관 하네싱까지 익혀요.',
      stages: [
        { stage: 1, code: 'H-1', title: 'LLM · 컨텍스트', desc: '토큰 · 컨텍스트 윈도우 · 프롬프트 캐시' },
        { stage: 2, code: 'H-2', title: '룰 · 스킬 · 훅', desc: 'AGENTS.md 헌법 · SKILL.md 매뉴얼 · 자동 훅' },
        { stage: 3, code: 'H-3', title: 'MCP 연결', desc: 'AI 세상의 만능 USB-C · 브라우저/도구 연동' },
        { stage: 4, code: 'H-4', title: '에이전트 하네싱', desc: '가드레일 · 검증 루프 · 컨텍스트 다이어트' },
        { stage: 5, code: 'H-5', title: '멀티에이전트 분업', desc: '배타적 파일 소유권 · 모델 라우팅 · 병렬 QA' },
        { stage: 6, code: 'H-6', title: '실전 감사 · 프로필 격리', desc: '데드 코드 · Dual Carbon · 프로필 격리 · 5대 게이트' },
      ],
    },
    papers: {
      id: 'papers',
      label: 'Track 3 · 거물급 논문 딥다이브 (Paper Lab)',
      icon: '03',
      description:
        "단순 추가순이 아니라 '기술이 어떻게 진화했는지' 계보 흐름대로 정리한 오픈액세스 핵심 Figure 해설 도서관이에요.",
      subtracks: [
        {
          id: 'ai',
          icon: '🤖',
          title: '트랙 A · AI · 멀티에이전트 명작 계보',
          lineage: 'Attention (2017) → CoT · ReAct (2022) → SWE-agent · MetaGPT · ChainSWE (2024–2026)',
          desc: '현대 LLM의 탄생부터 추론·도구 사용·멀티에이전트 소프트웨어 공학까지 계보순으로 읽어요.',
        },
        {
          id: 'game',
          icon: '🎮',
          title: '트랙 B · 게임공학 명작 계보',
          lineage: '물리 기반 접촉 피격 (2026) → 지연 보상 · 롤백 · 서울 8.9ms (2022 / 2026) → 게임필 · 타격감 → 모션 리타게팅 · Mixamo 274클립 (SIGGRAPH 2020)',
          desc: '격투 게임의 핵심 난제인 물리 접촉 피격, 멀티플레이 랙 보상, 조작감, 그리고 체형 초월 모션 리타게팅 원리를 실제 논문 Figure로 해부해요.',
        },
      ],
    },
  };

  const TRACK_SOURCES = [
    { url: './gamedev/decks.json', defaultTrack: 'gamedev', baseDir: './gamedev/' },
    { url: './ai-harness/decks.json', defaultTrack: 'ai-harness', baseDir: './ai-harness/' },
    { url: './papers/decks.json', defaultTrack: 'papers', baseDir: './papers/' },
  ];

  function esc(str) {
    return String(str == null ? '' : str)
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;')
      .replace(/'/g, '&#39;');
  }

  function escapeRegex(str) {
    return String(str).replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
  }

  /* ---------- localStorage Read Progress ---------- */
  function getReadSet() {
    try {
      const raw = window.localStorage.getItem(READ_STORAGE_KEY);
      const arr = raw ? JSON.parse(raw) : [];
      return new Set(Array.isArray(arr) ? arr.map(String) : []);
    } catch (_) {
      return new Set();
    }
  }

  function saveReadSet(set) {
    try {
      window.localStorage.setItem(READ_STORAGE_KEY, JSON.stringify(Array.from(set)));
    } catch (_) {
      // Ignore storage quota or private mode restrictions
    }
  }

  function markDeckRead(id) {
    if (!id) return false;
    const set = getReadSet();
    if (!set.has(id)) {
      set.add(id);
      saveReadSet(set);
      return true;
    }
    return false;
  }

  function toggleDeckRead(id) {
    const set = getReadSet();
    if (set.has(id)) {
      set.delete(id);
    } else {
      set.add(id);
    }
    saveReadSet(set);
    return set.has(id);
  }

  /* ---------- Image Path Resolution & Safe Fallback ---------- */
  function resolveAssetPaths(src, baseDir) {
    if (!src) return { primary: '', fallback: '' };
    const s = String(src).trim();
    if (
      s.startsWith('http://') ||
      s.startsWith('https://') ||
      s.startsWith('/') ||
      s.startsWith('../') ||
      s.startsWith('data:') ||
      s.startsWith('./gamedev/') ||
      s.startsWith('./ai-harness/') ||
      s.startsWith('./papers/') ||
      s.startsWith('./glossary/')
    ) {
      return { primary: s, fallback: '' };
    }
    if (s.startsWith('gamedev/') || s.startsWith('ai-harness/') || s.startsWith('papers/') || s.startsWith('glossary/')) {
      return { primary: `./${s}`, fallback: '' };
    }
    if (baseDir && s.startsWith('./assets/')) {
      const fname = s.slice('./assets/'.length);
      if (LEGACY_ROOT_ASSETS.has(fname)) {
        return { primary: s, fallback: `${baseDir}assets/${fname}` };
      }
      return { primary: `${baseDir}assets/${fname}`, fallback: s };
    }
    if (baseDir && s.startsWith('assets/')) {
      const fname = s.slice('assets/'.length);
      return { primary: `${baseDir}assets/${fname}`, fallback: `./assets/${fname}` };
    }
    if (baseDir && !s.startsWith('./')) {
      return { primary: `${baseDir}${s}`, fallback: `./${s}` };
    }
    return { primary: s, fallback: '' };
  }

  function imgTag(src, alt, baseDir, extraAttrs) {
    const { primary, fallback } = resolveAssetPaths(src, baseDir);
    const fbAttr = fallback ? ` data-fallback-src="${esc(fallback)}"` : '';
    return `<img src="${esc(primary)}" alt="${esc(alt || '')}"${fbAttr}${extraAttrs ? ` ${extraAttrs}` : ''} />`;
  }

  function bindImageFallbacks(root) {
    if (!root) return;
    root.querySelectorAll('img[data-fallback-src]').forEach((img) => {
      if (img.dataset.fbBound === '1') return;
      img.dataset.fbBound = '1';
      img.addEventListener('error', () => {
        const fb = img.getAttribute('data-fallback-src');
        if (fb && img.getAttribute('src') !== fb) {
          img.removeAttribute('data-fallback-src');
          img.src = fb;
        }
      });
    });
  }

  /* ---------- Schema Normalization for Multi-Track Merger ---------- */
  function normalizeTrackId(rawTrack, item, defaultTrack) {
    const t = String(rawTrack || '').trim().toLowerCase();
    if (t === 'gamedev' || t === 'game' || t === 'game-dev' || t === 'textbook') return 'gamedev';
    if (t === 'ai-harness' || t === 'ai_harness' || t === 'ai' || t === 'harness' || t === 'mcp') return 'ai-harness';
    if (t === 'papers' || t === 'paper' || t === 'research' || t === 'ax-papers') return 'papers';
    if (defaultTrack) return defaultTrack;
    if (item && (item.category === 'paper' || item.paper_meta || item.source_paper)) return 'papers';
    if (item && /ax-entry|harness|mcp|agent/i.test(`${item.id || ''} ${item.step_code || ''}`)) return 'ai-harness';
    return 'gamedev';
  }

  function normalizeSubtrack(item, track) {
    if (track !== 'papers') return '';
    const raw = String(
      item.subtrack || item.paper_track || item.lineage || item.sub_track || item.track_group || ''
    )
      .trim()
      .toLowerCase();
    if (/^(a|track[-_\s]?a|ai|ai[-_\s]?agents|llm|multiagent)/i.test(raw)) return 'ai';
    if (/^(b|track[-_\s]?b|game|gamedev|game[-_\s]?eng|combat|physics)/i.test(raw)) return 'game';
    const probe = `${item.step_code || ''} ${item.badge || ''} ${item.id || ''} ${item.title || ''}`.toLowerCase();
    if (/\ba-\d|\btrack\s*a|트랙\s*a|attention|transformer|\bcot\b|react|swe-agent|metagpt|chainswe/.test(probe)) {
      return 'ai';
    }
    return 'game';
  }

  function parseNumericOrder(item, track) {
    const direct = item.order ?? item.curriculum_order ?? item.step_order ?? item.sort_order;
    if (typeof direct === 'number' && Number.isFinite(direct)) return direct;
    if (typeof direct === 'string' && direct.trim() !== '' && !Number.isNaN(Number(direct))) {
      return Number(direct);
    }

    const codeStr = `${item.step_code || ''} ${item.badge || ''} ${item.id || ''}`;
    // Match Step 2a / Step 2b / H-3 / A-1 / B-2
    const m = codeStr.match(/(?:step|h|a|b)[-\s_]*(\d+)([a-z])?/i);
    if (m) {
      const base = parseInt(m[1], 10);
      const sub = m[2] ? (m[2].toLowerCase().charCodeAt(0) - 96) * 0.1 : 0;
      return base + sub;
    }

    if (typeof item.roadmap_stage === 'number') return item.roadmap_stage;
    if (typeof item.step_num === 'number') return item.step_num;
    if (typeof item.episode_num === 'number') return item.episode_num;
    if (track === 'papers' && item.paper_meta && item.paper_meta.year) return Number(item.paper_meta.year);
    return 999;
  }

  function inferRoadmapStage(item, track, order) {
    const rawStage = item.roadmap_stage ?? item.stage ?? item.step_num;
    if (typeof rawStage === 'number' && Number.isFinite(rawStage) && rawStage >= 1) {
      return Math.floor(rawStage);
    }
    const codeStr = `${item.subtrack || ''} ${item.step_code || ''} ${item.badge || ''} ${item.id || ''}`;
    if (track === 'gamedev') {
      const m = codeStr.match(/step[-\s_]*(\d+)/i);
      if (m) return Math.min(6, Math.max(1, parseInt(m[1], 10)));
      if (order >= 1 && order < 7) return Math.floor(order);
    }
    if (track === 'ai-harness') {
      const m = codeStr.match(/h[-\s_]*(\d+)/i);
      if (m) return Math.min(6, Math.max(1, parseInt(m[1], 10)));
      if (order >= 1 && order < 7) return Math.floor(order);
    }
    if (track === 'papers') {
      const m = codeStr.match(/[ab][-\s_]*(\d+)/i);
      if (m) return parseInt(m[1], 10);
      if (order >= 1 && order < 99) return Math.floor(order);
    }
    return 1;
  }

  function inferStepCode(item, track, subtrack, roadmapStage) {
    if (item.step_code || item.step_label) return String(item.step_code || item.step_label).trim();
    if (item.badge) {
      const badgeStr = String(item.badge);
      const abMatch = badgeStr.match(/\b([AB]-\d+(?:[·-]\d+)?)/i);
      if (track === 'papers' && abMatch) return abMatch[1].toUpperCase();
      const head = badgeStr.split('·')[0].trim();
      if (/^(Step\s*\d|H-\d|A-\d|B-\d)/i.test(head)) {
        return head;
      }
    }
    if (track === 'gamedev') return `Step ${roadmapStage}`;
    if (track === 'ai-harness') return `H-${roadmapStage}`;
    if (track === 'papers') return `${subtrack === 'ai' ? 'A' : 'B'}-${roadmapStage}`;
    return item.badge || 'STEP';
  }

  function normalizePaperInfo(raw) {
    if (!raw || typeof raw !== 'object') return null;
    const title = raw.title || raw.original_title || raw.paper_title || raw.name || '';
    const url = raw.url || raw.arxiv_url || raw.doi_url || raw.link || '';
    const year = raw.year || '';
    const authors = raw.authors || '';
    const venue = raw.venue || raw.journal || '';
    const arxivId =
      raw.arxiv_id ||
      raw.id ||
      raw.citation ||
      (url && url.includes('arxiv.org') ? 'arXiv 원문' : url ? '논문 원문' : '');
    if (!title && !url && !arxivId) return null;
    return { title, authors, year, venue, url, arxiv_id: arxivId };
  }

  function normalizeSlide(rawSlide, baseDir) {
    const s = Object.assign({}, rawSlide || {});
    let visual = s.visual || null;
    if (!visual && (s.image || s.figure || s.src)) {
      visual = {
        type: 'image',
        src: s.image || s.figure || s.src,
        alt: s.image_alt || s.alt || s.title || '',
        caption: s.caption || s.image_caption || '',
        source_url: s.source_url || '',
        source_label: s.source_label || '',
      };
    }
    if (visual && visual.type === 'compare') {
      const leftSrc = visual.left_src || (visual.left && visual.left.src) || '';
      const rightSrc = visual.right_src || (visual.right && visual.right.src) || '';
      visual = Object.assign({}, visual, {
        left_src: leftSrc,
        right_src: rightSrc,
        left_label: visual.left_label || (visual.left && visual.left.label) || 'HeroCraft 화면',
        right_label: visual.right_label || (visual.right && visual.right.label) || '원리 비교',
        left_alt: visual.left_alt || (visual.left && visual.left.alt) || s.title || '',
        right_alt: visual.right_alt || (visual.right && visual.right.alt) || s.title || '',
      });
    }
    return Object.assign({}, s, {
      kicker: s.kicker || '',
      title: s.title || '',
      body: s.body || s.text || s.content || '',
      speech: s.speech || s.one_liner || s.takeaway || s.summary || '',
      visual,
      source_paper: normalizePaperInfo(s.source_paper || s.paper_meta || null),
      _baseDir: baseDir || '',
    });
  }

  function normalizeDeck(rawItem, defaultTrack, baseDir) {
    const item = Object.assign({}, rawItem || {});
    const track = normalizeTrackId(item.track, item, defaultTrack);
    const subtrack = normalizeSubtrack(item, track);
    const order = parseNumericOrder(item, track);
    const roadmapStage = inferRoadmapStage(item, track, order);

    const stepCode = inferStepCode(item, track, subtrack, roadmapStage);

    const paperInfo = normalizePaperInfo(item.source_paper || item.paper_meta || null);
    const slides = Array.isArray(item.slides) ? item.slides.map((s) => normalizeSlide(s, baseDir)) : [];
    const glossary = Array.isArray(item.glossary)
      ? item.glossary
      : Array.isArray(item.mini_glossary)
        ? item.mini_glossary
        : [];

    const coverImage =
      item.cover_image ||
      item.cover ||
      (slides[0] && slides[0].visual && (slides[0].visual.src || slides[0].visual.left_src)) ||
      './assets/analogy_ep01_pillars.webp';

    return Object.assign({}, item, {
      id: String(item.id || `deck-${track}-${order}`),
      track,
      subtrack,
      roadmap_stage: roadmapStage,
      step_code: stepCode,
      order,
      next_id: item.next_id || null,
      prev_id: item.prev_id || null,
      category: item.category || (track === 'papers' ? 'paper' : 'hanjum'),
      badge: item.badge || stepCode,
      date: item.date || '2026-12-03',
      read_minutes: item.read_minutes || 3,
      title: item.title || '제목 없음',
      subtitle: item.subtitle || '',
      why_know: item.why_know || item.why || '',
      cover_image: coverImage,
      cover_alt: item.cover_alt || item.title || '',
      tags: Array.isArray(item.tags) ? item.tags : [],
      department: item.department || '',
      director_prompt: item.director_prompt || item.director_command || item.command || '',
      glossary,
      source_paper: paperInfo,
      paper_meta: item.paper_meta || paperInfo,
      slides,
      _baseDir: baseDir || '',
    });
  }

  function extractItemsFromPayload(payload) {
    if (!payload) return [];
    if (Array.isArray(payload)) return payload;
    if (Array.isArray(payload.items)) return payload.items;
    if (Array.isArray(payload.decks)) return payload.decks;
    return [];
  }

  async function fetchJsonSafe(url) {
    try {
      const res = await fetch(url, { cache: 'no-store' });
      if (!res.ok) return null;
      return await res.json();
    } catch (_) {
      return null;
    }
  }

  async function loadAllData() {
    const [baseResult, glossaryResult] = await Promise.allSettled([
      fetchJsonSafe('../data/learning.json'),
      fetchJsonSafe('../data/glossary.json'),
    ]);

    const baseData = baseResult.status === 'fulfilled' && baseResult.value ? baseResult.value : {};
    const glossaryData =
      glossaryResult.status === 'fulfilled' && glossaryResult.value
        ? glossaryResult.value
        : { categories: [], terms: [] };

    const mergedMap = new Map();
    extractItemsFromPayload(baseData).forEach((raw) => {
      const norm = normalizeDeck(raw, '', '');
      mergedMap.set(norm.id, norm);
    });

    // Dynamic multi-track merge via Promise.allSettled unless baseData explicitly indicates consolidated build
    if (!baseData.merged_all_tracks) {
      const trackResults = await Promise.allSettled(
        TRACK_SOURCES.map(async (src) => {
          const payload = await fetchJsonSafe(src.url);
          return { src, payload };
        })
      );

      trackResults.forEach((res) => {
        if (res.status !== 'fulfilled' || !res.value || !res.value.payload) return;
        const { src, payload } = res.value;
        extractItemsFromPayload(payload).forEach((raw) => {
          const norm = normalizeDeck(raw, src.defaultTrack, src.baseDir);
          if (mergedMap.has(norm.id)) {
            const existing = mergedMap.get(norm.id);
            // Track file overrides fallback, keeping any missing fields from fallback
            mergedMap.set(norm.id, Object.assign({}, existing, norm));
          } else {
            mergedMap.set(norm.id, norm);
          }
        });
      });
    }

    const tracks = Object.assign({}, DEFAULT_TRACKS, baseData.tracks || {});

    // Deduplicate superseded legacy fallback IDs when dedicated track decks are loaded,
    // while preserving an alias map so legacy URLs (?id=hanjum-01, ?id=hanjum-02, ?id=ax-entry-01) resolve cleanly!
    const deckAliases = new Map();
    const supersedePairs = [
      ['hanjum-01', 'gamedev-step1-skeleton'],
      ['hanjum-02', 'gamedev-step2-fsm'],
      ['hanjum-07', 'gamedev-step6b-overnight-ops'],
      ['hanjum-08', 'harness-h6-deadcode-dual-audit'],
      ['hanjum-09', 'gamedev-step4b-modular-avatar'],
      ['hanjum-09-avatar', 'gamedev-step4b-modular-avatar'],
      ['hanjum-09-aside', 'harness-h6b-profile-isolation-gates'],
      ['hanjum-10', 'gamedev-step4-graphics'],
      ['ax-entry-01', 'harness-h5-multi-agent-ops'],
      ['paper-2026-contact-physics', 'paper-b1-contact-motion'],
      ['paper-2022-latency-rollback', 'paper-b2-rollback-seoul'],
    ];
    supersedePairs.forEach(([legacyId, canonicalId]) => {
      if (mergedMap.has(canonicalId)) {
        if (mergedMap.has(legacyId)) {
          mergedMap.delete(legacyId);
        }
        deckAliases.set(legacyId, canonicalId);
      } else if (mergedMap.has(legacyId)) {
        deckAliases.set(canonicalId, legacyId);
      }
    });

    // Also supersede legacy paper fallbacks if papers/decks.json loaded upgraded versions of the same arXiv/DOI paper
    const legacyPaperArxiv = [
      { legacyId: 'paper-2026-contact-physics', needle: '2604.07984' },
      { legacyId: 'paper-2022-latency-rollback', needle: '2604.15044' },
    ];
    legacyPaperArxiv.forEach(({ legacyId, needle }) => {
      if (!mergedMap.has(legacyId)) return;
      for (const [id, d] of mergedMap.entries()) {
        if (id === legacyId || d.track !== 'papers') continue;
        const citeStr = `${d.source_paper ? `${d.source_paper.arxiv_id} ${d.source_paper.url}` : ''} ${d.id}`.toLowerCase();
        if (citeStr.includes(needle)) {
          mergedMap.delete(legacyId);
          deckAliases.set(legacyId, id);
          break;
        }
      }
    });

    const items = Array.from(mergedMap.values());

    // Build glossary lookup + keyword matcher
    const terms = Array.isArray(glossaryData.terms) ? glossaryData.terms : [];
    const categories = Array.isArray(glossaryData.categories) ? glossaryData.categories : [];
    const catMap = new Map(categories.map((c) => [c.id, c]));
    const termMap = new Map(terms.map((t) => [t.id, t]));

    return {
      updated_at: baseData.updated_at || glossaryData.updated_at || '2026-12-03 KST',
      tracks,
      items,
      deckAliases,
      resolveDeckId(rawId) {
        if (!rawId) return '';
        if (mergedMap.has(rawId)) return rawId;
        if (deckAliases.has(rawId)) return deckAliases.get(rawId);
        return '';
      },
      glossary: {
        title: glossaryData.title || 'BioForge · HeroCraft 실전 그림 용어사전',
        categories,
        catMap,
        terms,
        termMap,
        matcher: buildTermMatcher(terms),
      },
    };
  }

  /* ---------- Inline Glossary Matcher & Safe HTML Annotator ---------- */
  function buildTermMatcher(terms) {
    const entries = [];
    const seen = new Set();

    terms.forEach((t) => {
      const candidates = new Set();
      if (Array.isArray(t.keywords)) {
        t.keywords.forEach((kw) => {
          if (kw && String(kw).trim().length >= 2) candidates.add(String(kw).trim());
        });
      }
      if (t.term && String(t.term).trim().length >= 2) {
        candidates.add(String(t.term).trim());
      }
      candidates.forEach((kw) => {
        const key = kw.toLowerCase();
        if (!seen.has(key)) {
          seen.add(key);
          entries.push({
            kw,
            lower: key,
            termId: t.id,
            termLabel: t.term,
            asciiOnly: /^[A-Za-z0-9_+./:-]+$/.test(kw),
          });
        }
      });
    });

    // Longest match first so "롤백 넷코드" beats "롤백", "상태머신(FSM)" beats "상태머신"
    entries.sort((a, b) => b.kw.length - a.kw.length);
    if (!entries.length) return null;

    const lookup = new Map();
    entries.forEach((e) => lookup.set(e.lower, e));
    const pattern = entries.map((e) => escapeRegex(e.kw)).join('|');
    return {
      regex: new RegExp(pattern, 'gi'),
      lookup,
    };
  }

  function isAsciiWordChar(ch) {
    return Boolean(ch) && /[A-Za-z0-9_]/.test(ch);
  }

  function annotateTermsHtml(rawText, glossary) {
    const text = String(rawText == null ? '' : rawText);
    if (!text || !glossary || !glossary.matcher) return esc(text);

    const { regex, lookup } = glossary.matcher;
    regex.lastIndex = 0;

    let out = '';
    let lastIdx = 0;
    const usedTermIds = new Set();
    let match;

    while ((match = regex.exec(text)) !== null) {
      const matchedStr = match[0];
      const start = match.index;
      const end = start + matchedStr.length;
      const entry = lookup.get(matchedStr.toLowerCase());
      if (!entry) continue;

      // Prevent ASCII abbreviations (IK, LLM, MCP, OTG, SSS, IPS) from matching inside English words
      if (entry.asciiOnly) {
        const prevCh = start > 0 ? text[start - 1] : '';
        const nextCh = end < text.length ? text[end] : '';
        if (isAsciiWordChar(prevCh) || isAsciiWordChar(nextCh)) {
          continue;
        }
      }

      // Highlight each distinct term at most once per text block for clean readability
      if (usedTermIds.has(entry.termId)) {
        continue;
      }

      usedTermIds.add(entry.termId);
      out += esc(text.slice(lastIdx, start));
      out += `<button type="button" class="term-tip-btn" data-term-id="${esc(entry.termId)}" title="${esc(entry.termLabel)} 뜻 보기">${esc(matchedStr)}</button>`;
      lastIdx = end;
    }

    out += esc(text.slice(lastIdx));
    return out;
  }

  function findGlossaryIdForTag(tagText, glossary) {
    if (!tagText || !glossary || !glossary.terms.length) return null;
    const clean = String(tagText).trim().toLowerCase();
    for (const t of glossary.terms) {
      if (t.term.toLowerCase() === clean || t.en.toLowerCase() === clean) return t.id;
      if (Array.isArray(t.keywords)) {
        for (const kw of t.keywords) {
          if (String(kw).toLowerCase() === clean || clean.includes(String(kw).toLowerCase())) {
            if (String(kw).length >= 2) return t.id;
          }
        }
      }
    }
    return null;
  }

  /* ---------- Shared Inline Term Popup / Mobile Bottom Sheet ---------- */
  function createTermPopupController(appData) {
    const backdrop = document.getElementById('term-popup');
    const closeBtn = document.getElementById('term-popup-close');
    const svgEl = document.getElementById('term-popup-svg');
    const catEl = document.getElementById('term-popup-cat');
    const titleEl = document.getElementById('term-popup-title');
    const enEl = document.getElementById('term-popup-en');
    const analogyEl = document.getElementById('term-popup-analogy');
    const meaningEl = document.getElementById('term-popup-meaning');
    const usageEl = document.getElementById('term-popup-usage');
    const glossaryLink = document.getElementById('term-popup-glossary-link');
    const deckLink = document.getElementById('term-popup-deck-link');

    const currentPage = document.body.getAttribute('data-page');
    const rawCurrentDeckId = new URLSearchParams(window.location.search).get('id');
    const currentDeckId = appData.resolveDeckId(rawCurrentDeckId) || rawCurrentDeckId;

    const close = () => {
      if (backdrop) backdrop.hidden = true;
    };

    const open = (termId) => {
      const term = appData.glossary.termMap.get(termId);
      if (!term || !backdrop) return;
      const cat = appData.glossary.catMap.get(term.category);
      if (svgEl) {
        svgEl.src = (cat && cat.svg) || './glossary/cat_combat.svg';
        svgEl.alt = `${term.category_label || ''} 도식 아이콘`;
      }
      if (catEl) catEl.textContent = `${term.category_label || term.category}`;
      if (titleEl) titleEl.textContent = term.term;
      if (enEl) enEl.textContent = term.en || '';
      if (analogyEl) analogyEl.textContent = term.analogy || '';
      if (meaningEl) meaningEl.textContent = term.meaning || '';
      if (usageEl) usageEl.textContent = term.herocraft_usage || '';

      if (glossaryLink) {
        glossaryLink.href = `./?tab=glossary&term=${encodeURIComponent(term.id)}`;
      }
      if (deckLink) {
        const resolvedDeckId = appData.resolveDeckId(term.related_deck_id);
        if (resolvedDeckId && !(currentPage === 'deck' && currentDeckId === resolvedDeckId)) {
          deckLink.href = `./deck.html?id=${encodeURIComponent(resolvedDeckId)}`;
          deckLink.hidden = false;
        } else {
          deckLink.hidden = true;
        }
      }

      backdrop.hidden = false;
      if (closeBtn) closeBtn.focus();
    };

    if (closeBtn) closeBtn.addEventListener('click', close);
    if (backdrop) {
      backdrop.addEventListener('click', (ev) => {
        if (ev.target === backdrop) close();
      });
    }

    document.addEventListener('click', (ev) => {
      const btn = ev.target.closest('[data-term-id]');
      if (!btn) return;
      const termId = btn.getAttribute('data-term-id');
      if (termId) {
        ev.preventDefault();
        open(termId);
      }
    });

    document.addEventListener('keydown', (ev) => {
      if (ev.key === 'Escape' && backdrop && !backdrop.hidden) {
        close();
      }
    });

    return { open, close, isOpen: () => Boolean(backdrop && !backdrop.hidden) };
  }

  /* ---------- Sorting & Next-Chapter Resolution ---------- */
  function sortCurriculum(decks) {
    return [...decks].sort((a, b) => {
      if (a.order !== b.order) return a.order - b.order;
      if (a.roadmap_stage !== b.roadmap_stage) return a.roadmap_stage - b.roadmap_stage;
      return (a.date || '').localeCompare(b.date || '') || (a.episode_num || 0) - (b.episode_num || 0);
    });
  }

  function sortLatest(decks) {
    return [...decks].sort((a, b) => {
      const d = (b.date || '').localeCompare(a.date || '');
      if (d !== 0) return d;
      if ((b.episode_num || 0) !== (a.episode_num || 0)) return (b.episode_num || 0) - (a.episode_num || 0);
      return (b.order || 0) - (a.order || 0);
    });
  }

  function buildTrackReadingOrder(allItems) {
    const gamedev = sortCurriculum(allItems.filter((d) => d.track === 'gamedev'));
    const ai = sortCurriculum(allItems.filter((d) => d.track === 'ai-harness'));
    const papersA = sortCurriculum(allItems.filter((d) => d.track === 'papers' && d.subtrack === 'ai'));
    const papersB = sortCurriculum(allItems.filter((d) => d.track === 'papers' && d.subtrack !== 'ai'));
    return [...gamedev, ...ai, ...papersA, ...papersB];
  }

  function resolveNeighbors(deck, allItems, resolveIdFn) {
    const byId = new Map(allItems.map((d) => [d.id, d]));
    const resolveId = resolveIdFn || ((id) => (byId.has(id) ? id : ''));

    // Same-group sequence first (same track, and same subtrack for papers)
    const sameGroup = sortCurriculum(
      allItems.filter((d) => d.track === deck.track && (deck.track !== 'papers' || d.subtrack === deck.subtrack))
    );
    const idxInGroup = sameGroup.findIndex((d) => d.id === deck.id);

    // 1. Explicit next_id if present and loaded (with alias resolution)
    const nextResolved = deck.next_id ? resolveId(deck.next_id) : '';
    let nextDeck = nextResolved && byId.has(nextResolved) ? byId.get(nextResolved) : null;
    // 2. Otherwise next order in same track/subtrack
    if (!nextDeck && idxInGroup >= 0 && idxInGroup + 1 < sameGroup.length) {
      nextDeck = sameGroup[idxInGroup + 1];
    }
    // 3. Otherwise transition smoothly to next track in textbook flow
    if (!nextDeck) {
      const globalOrder = buildTrackReadingOrder(allItems);
      const gIdx = globalOrder.findIndex((d) => d.id === deck.id);
      if (gIdx >= 0 && gIdx + 1 < globalOrder.length) {
        nextDeck = globalOrder[gIdx + 1];
      }
    }

    const prevResolved = deck.prev_id ? resolveId(deck.prev_id) : '';
    let prevDeck = prevResolved && byId.has(prevResolved) ? byId.get(prevResolved) : null;
    if (!prevDeck && idxInGroup > 0) {
      prevDeck = sameGroup[idxInGroup - 1];
    }

    return { nextDeck, prevDeck };
  }

  /* ==========================================================================
     HUB PAGE RENDERER (index.html)
     ========================================================================== */
  function renderHub(appData) {
    const { items, tracks, glossary } = appData;
    const contentEl = document.getElementById('learning-content');
    const roadmapWrap = document.getElementById('roadmap-strip-wrap');
    const resultEl = document.getElementById('hub-result-summary');
    const updatedEl = document.getElementById('hub-updated-at');
    const trackControlsBar = document.getElementById('track-controls-bar');
    const glossaryControlsBar = document.getElementById('glossary-controls-bar');
    const searchInput = document.getElementById('filter-search');
    const glossSearchInput = document.getElementById('glossary-search');
    const glossMatchCount = document.getElementById('glossary-match-count');
    const glossCatPills = document.getElementById('glossary-cat-pills');
    const tabBtns = Array.from(document.querySelectorAll('.hub-tab-btn'));
    const sortBtns = Array.from(document.querySelectorAll('.sort-toggle-btn'));

    const gamedevItems = items.filter((d) => d.track === 'gamedev');
    const aiItems = items.filter((d) => d.track === 'ai-harness');
    const paperItems = items.filter((d) => d.track === 'papers');

    const setText = (id, val) => {
      const el = document.getElementById(id);
      if (el) el.textContent = String(val);
    };

    setText('stat-gamedev-count', gamedevItems.length);
    setText('stat-ai-count', aiItems.length);
    setText('stat-papers-count', paperItems.length);
    setText('stat-glossary-count', `${glossary.terms.length}`);
    setText('tab-count-gamedev', gamedevItems.length);
    setText('tab-count-ai', aiItems.length);
    setText('tab-count-papers', paperItems.length);
    setText('tab-count-glossary', glossary.terms.length);
    if (updatedEl) updatedEl.textContent = `UPDATED: ${appData.updated_at}`;

    const updateProgressUI = () => {
      const readSet = getReadSet();
      const total = items.length;
      const done = items.filter((d) => readSet.has(d.id)).length;
      const pct = total ? Math.round((done / total) * 100) : 0;
      setText('progress-label', `학습 진도 ${done} / ${total}편 완료`);
      setText('progress-pct', `${pct}%`);
      const fill = document.getElementById('progress-bar-fill');
      const wrap = document.getElementById('progress-bar-wrap');
      if (fill) fill.style.width = `${pct}%`;
      if (wrap) wrap.setAttribute('aria-valuenow', String(pct));
    };

    // Parse URL params cleanly (default: Track 1 Agent Systems; backward-compatible with ?tab=gamedev / ?tab=hanjum / ?tab=paper)
    const params = new URLSearchParams(window.location.search);
    const rawTab = (params.get('tab') || 'ai-harness').toLowerCase();
    let activeTab = 'ai-harness';
    if (rawTab === 'gamedev' || rawTab === 'game' || rawTab === 'hanjum') activeTab = 'gamedev';
    else if (rawTab === 'papers' || rawTab === 'paper') activeTab = 'papers';
    else if (rawTab === 'glossary' || rawTab === 'dict') activeTab = 'glossary';
    else activeTab = 'ai-harness';

    let sortMode = params.get('sort') === 'latest' ? 'latest' : 'curriculum';
    let glossaryCat = params.get('cat') || 'all';
    let highlightTermId = params.get('term') || '';
    if (highlightTermId) {
      activeTab = 'glossary';
      glossaryCat = 'all';
    }

    // Build Glossary Category Pills
    const renderGlossaryCatPills = () => {
      if (!glossCatPills) return;
      const totalTerms = glossary.terms.length;
      const allBtn = `
        <button type="button" class="gloss-cat-btn${glossaryCat === 'all' ? ' is-active' : ''}" data-gcat="all" role="tab" aria-selected="${glossaryCat === 'all'}">
          <span>전체</span>
          <span class="gloss-cat-count mono">${totalTerms}</span>
        </button>
      `;
      const catBtns = glossary.categories
        .map((c) => {
          const count = glossary.terms.filter((t) => t.category === c.id).length;
          const active = glossaryCat === c.id;
          return `
            <button type="button" class="gloss-cat-btn${active ? ' is-active' : ''}" data-gcat="${esc(c.id)}" role="tab" aria-selected="${active}">
              <img src="${esc(c.svg)}" alt="" width="20" height="20" />
              <span>${esc(c.label)}</span>
              <span class="gloss-cat-count mono">${count}</span>
            </button>
          `;
        })
        .join('');
      glossCatPills.innerHTML = allBtn + catBtns;
    };

    const syncControlsUI = () => {
      tabBtns.forEach((btn) => {
        const match = btn.getAttribute('data-tab') === activeTab;
        btn.classList.toggle('is-active', match);
        btn.setAttribute('aria-selected', match ? 'true' : 'false');
      });
      sortBtns.forEach((btn) => {
        const match = btn.getAttribute('data-sort') === sortMode;
        btn.classList.toggle('is-active', match);
        btn.setAttribute('aria-pressed', match ? 'true' : 'false');
      });
      const isGlossary = activeTab === 'glossary';
      if (trackControlsBar) trackControlsBar.hidden = isGlossary;
      if (glossaryControlsBar) glossaryControlsBar.hidden = !isGlossary;
      if (isGlossary) renderGlossaryCatPills();
    };

    const filterDecksByQuery = (list, q) => {
      if (!q) return list;
      return list.filter((it) => {
        const hay = [
          it.step_code,
          it.title,
          it.subtitle,
          it.why_know,
          it.badge,
          it.department,
          (it.tags || []).join(' '),
          it.source_paper ? `${it.source_paper.title} ${it.source_paper.authors} ${it.source_paper.arxiv_id}` : '',
        ]
          .join(' ')
          .toLowerCase();
        return hay.includes(q);
      });
    };

    const renderTagsHtml = (tags) =>
      (tags || [])
        .slice(0, 4)
        .map((t) => {
          const matchedId = findGlossaryIdForTag(t, glossary);
          if (matchedId) {
            return `<button type="button" class="deck-tag is-glossary-link" data-term-id="${esc(matchedId)}" title="용어 뜻 바로 보기">#${esc(t)}</button>`;
          }
          return `<span class="deck-tag">#${esc(t)}</span>`;
        })
        .join('');

    const renderPaperCiteHtml = (item) => {
      const p = item.source_paper;
      if (!p) return '';
      const linkHtml = p.url
        ? `<a href="${esc(p.url)}" target="_blank" rel="noopener">${esc(p.arxiv_id || '원문 보기')} ↗</a>`
        : '';
      return `
        <div class="deck-paper-cite mono">
          <span>📄 ${esc(p.title)}${p.year ? ` (${esc(p.year)})` : ''}</span>
          ${linkHtml}
        </div>
      `;
    };

    const renderRoadmapStrip = (trackKey, trackDecks, readSet) => {
      if (!roadmapWrap) return;
      const trackMeta = tracks[trackKey];
      if (!trackMeta || !Array.isArray(trackMeta.stages) || sortMode !== 'curriculum') {
        roadmapWrap.innerHTML = '';
        return;
      }

      const stageDoneCount = trackMeta.stages.filter((st) => {
        const stageDecks = trackDecks.filter((d) => d.roadmap_stage === st.stage);
        return stageDecks.length > 0 && stageDecks.every((d) => readSet.has(d.id));
      }).length;

      const nodesHtml = trackMeta.stages
        .map((st) => {
          const stageDecks = sortCurriculum(trackDecks.filter((d) => d.roadmap_stage === st.stage));
          const hasDecks = stageDecks.length > 0;
          const allDone = hasDecks && stageDecks.every((d) => readSet.has(d.id));
          const stateClass = allDone ? 'is-done' : hasDecks ? 'is-ready' : 'is-upcoming';
          const circleText = allDone ? '✓' : String(st.stage);
          const targetId = hasDecks ? `chapter-${stageDecks[0].id}` : '';
          const statusSub = hasDecks
            ? `${st.desc}${stageDecks.length > 1 ? ` · ${stageDecks.length}편` : ''}`
            : `${st.desc} (편집 중)`;

          return `
            <button type="button" class="roadmap-node ${stateClass}" ${
              targetId ? `data-jump-chapter="${esc(targetId)}"` : 'disabled'
            }>
              <span class="roadmap-circle mono">${circleText}</span>
              <span class="roadmap-node-code mono">${esc(st.code)}</span>
              <span class="roadmap-node-title">${esc(st.title)}</span>
              <span class="roadmap-node-sub">${esc(statusSub)}</span>
            </button>
          `;
        })
        .join('');

      roadmapWrap.innerHTML = `
        <section class="roadmap-panel" aria-label="${esc(trackMeta.label)} 학습 로드맵">
          <div class="roadmap-head">
            <div>
              <h2 class="roadmap-title">${esc(trackMeta.icon || '')} ${esc(trackMeta.label)} 로드맵</h2>
              <p class="roadmap-desc">${esc(trackMeta.description || '')}</p>
            </div>
            <span class="roadmap-progress-chip mono">완료 ${stageDoneCount} / ${trackMeta.stages.length}단계</span>
          </div>
          <div class="roadmap-nodes" style="--stage-count:${trackMeta.stages.length};">
            ${nodesHtml}
          </div>
        </section>
      `;

      roadmapWrap.querySelectorAll('[data-jump-chapter]').forEach((btn) => {
        btn.addEventListener('click', () => {
          const target = document.getElementById(btn.getAttribute('data-jump-chapter'));
          if (target) target.scrollIntoView({ behavior: 'smooth', block: 'center' });
        });
      });
    };

    const renderChapterRowHtml = (item, idx, readSet) => {
      const isRead = readSet.has(item.id);
      const slideCount = item.slides.length;
      const badgeCls = item.track === 'ai-harness' ? ' is-ai' : item.track === 'papers' ? ' is-paper' : '';
      const railNum = isRead ? '✓' : String(idx + 1).padStart(2, '0');

      return `
        <div class="chapter-row${isRead ? ' is-read' : ''}" id="chapter-${esc(item.id)}">
          <div class="chapter-rail" aria-hidden="true">
            <span class="chapter-num-circle mono">${railNum}</span>
            <span class="chapter-rail-line"></span>
          </div>
          <article class="chapter-card${isRead ? ' is-read' : ''}${badgeCls}">
            <a class="chapter-media" href="./deck.html?id=${encodeURIComponent(item.id)}" aria-label="${esc(item.title)} 슬라이드 열기">
              ${imgTag(item.cover_image, item.cover_alt || item.title, item._baseDir, 'loading="lazy" width="1280" height="720"')}
              <div class="chapter-media-top mono">
                <span class="step-badge-pill${badgeCls}">${esc(item.step_code)}</span>
                ${isRead ? '<span class="read-done-pill">✓ 읽음</span>' : ''}
              </div>
              <span class="deck-slide-pill mono">${slideCount}장 · ${esc(item.read_minutes)}분 컷</span>
            </a>
            <div class="chapter-body">
              <div class="chapter-meta-row mono">
                <span>${esc(item.badge)} · ${esc(item.date)}</span>
                <button type="button" class="read-toggle-btn${isRead ? ' is-read' : ''}" data-toggle-read="${esc(item.id)}">
                  ${isRead ? '✓ 읽기 완료' : '○ 읽음 표시'}
                </button>
              </div>
              <h3 class="deck-card-title">
                <a href="./deck.html?id=${encodeURIComponent(item.id)}">${esc(item.title)}</a>
              </h3>
              ${item.subtitle ? `<p class="deck-card-sub">${esc(item.subtitle)}</p>` : ''}
              ${
                item.why_know
                  ? `<div class="deck-why-box"><strong>왜 알아야 하나요?</strong> ${esc(item.why_know)}</div>`
                  : ''
              }
              ${renderPaperCiteHtml(item)}
              <div class="deck-tags">${renderTagsHtml(item.tags)}</div>
              <div class="deck-card-foot">
                <span class="deck-card-dept mono">${esc(item.department)}</span>
                <a class="deck-open-btn" href="./deck.html?id=${encodeURIComponent(item.id)}">
                  ${esc(item.step_code)} 슬라이드 읽기 →
                </a>
              </div>
            </div>
          </article>
        </div>
      `;
    };

    const renderDeckCardHtml = (item, readSet) => {
      const isRead = readSet.has(item.id);
      const isPaper = item.track === 'papers';
      const isAi = item.track === 'ai-harness';
      const slideCount = item.slides.length;
      const rawBadge = String(item.badge || '');
      const badgeText =
        isPaper && rawBadge.startsWith('트랙')
          ? `${item.subtrack === 'ai' ? '🤖' : '🎮'} ${esc(rawBadge)}`
          : isPaper
            ? `${item.subtrack === 'ai' ? '🤖 트랙 A' : '🎮 트랙 B'} · ${esc(rawBadge)}`
            : rawBadge.startsWith(item.step_code)
              ? esc(rawBadge)
              : `${esc(item.step_code)} · ${esc(rawBadge)}`;

      return `
        <article class="deck-card${isPaper ? ' is-paper' : ''}${isAi ? ' is-ai' : ''}${isRead ? ' is-read' : ''}" id="chapter-${esc(item.id)}">
          <div class="deck-card-top mono">
            <span class="deck-card-badge">${badgeText}</span>
            <span>${esc(item.date)} · ${esc(item.read_minutes)}분 컷</span>
          </div>
          <a class="deck-card-media" href="./deck.html?id=${encodeURIComponent(item.id)}" aria-label="${esc(item.title)} 슬라이드 열기">
            ${imgTag(item.cover_image, item.cover_alt || item.title, item._baseDir, 'loading="lazy" width="1280" height="720"')}
            <span class="deck-slide-pill mono">${slideCount}장 슬라이드${isRead ? ' · ✓ 읽음' : ''}</span>
          </a>
          <div class="deck-card-body">
            <div class="chapter-meta-row mono">
              <span>${esc(item.step_code)}</span>
              <button type="button" class="read-toggle-btn${isRead ? ' is-read' : ''}" data-toggle-read="${esc(item.id)}">
                ${isRead ? '✓ 읽기 완료' : '○ 읽음 표시'}
              </button>
            </div>
            <h3 class="deck-card-title">
              <a href="./deck.html?id=${encodeURIComponent(item.id)}">${esc(item.title)}</a>
            </h3>
            ${item.subtitle ? `<p class="deck-card-sub">${esc(item.subtitle)}</p>` : ''}
            ${
              item.why_know
                ? `<div class="deck-why-box"><strong>왜 알아야 하나요?</strong> ${esc(item.why_know)}</div>`
                : ''
            }
            ${renderPaperCiteHtml(item)}
            <div class="deck-tags">${renderTagsHtml(item.tags)}</div>
            <div class="deck-card-foot">
              <span class="deck-card-dept mono">${esc(item.department)}</span>
              <a class="deck-open-btn" href="./deck.html?id=${encodeURIComponent(item.id)}">
                3분 슬라이드 보기 →
              </a>
            </div>
          </div>
        </article>
      `;
    };

    const renderGlossaryView = () => {
      if (!contentEl) return;
      if (roadmapWrap) roadmapWrap.innerHTML = '';

      const q = (glossSearchInput ? glossSearchInput.value : '').trim().toLowerCase();

      const filtered = glossary.terms.filter((t) => {
        if (glossaryCat !== 'all' && t.category !== glossaryCat) return false;
        if (q) {
          const hay = [
            t.term,
            t.en,
            t.category_label,
            t.analogy,
            t.meaning,
            t.herocraft_usage,
            (t.keywords || []).join(' '),
          ]
            .join(' ')
            .toLowerCase();
          if (!hay.includes(q)) return false;
        }
        return true;
      });

      if (glossMatchCount) glossMatchCount.textContent = `${filtered.length} / ${glossary.terms.length}개 용어`;
      if (resultEl) resultEl.textContent = `VISUAL GLOSSARY · ${filtered.length} / ${glossary.terms.length} TERMS`;

      const overviewHtml = `
        <div class="glossary-cat-overview" aria-label="카테고리별 도식 요약">
          ${glossary.categories
            .map((c) => {
              const cnt = glossary.terms.filter((t) => t.category === c.id).length;
              const isAct = glossaryCat === c.id;
              return `
                <button type="button" class="gloss-overview-card${isAct ? ' is-active' : ''}" data-gcat-card="${esc(c.id)}">
                  <div class="gloss-overview-top">
                    <img src="${esc(c.svg)}" alt="${esc(c.label)} 아이콘" width="34" height="34" />
                    <span class="gloss-overview-count mono">${cnt}개</span>
                  </div>
                  <span class="gloss-overview-label">${esc(c.label)}</span>
                  <span class="gloss-overview-desc">${esc(c.desc)}</span>
                </button>
              `;
            })
            .join('')}
        </div>
      `;

      const cardsHtml = filtered.length
        ? `<div class="glossary-grid-hub">${filtered
            .map((t) => {
              const cat = glossary.catMap.get(t.category);
              const catSvg = (cat && cat.svg) || './glossary/cat_combat.svg';
              const isHl = highlightTermId && highlightTermId === t.id;
              const resolvedRelId = appData.resolveDeckId(t.related_deck_id);
              const relatedDeck = resolvedRelId ? items.find((d) => d.id === resolvedRelId) : null;

              return `
                <article class="gloss-entry-card${isHl ? ' is-highlighted' : ''}" id="gloss-term-${esc(t.id)}">
                  <div class="gloss-entry-head">
                    <div class="gloss-entry-svg-wrap">
                      <img src="${esc(catSvg)}" alt="${esc(t.category_label)} 도식" width="46" height="46" />
                      <span class="gloss-entry-emoji" aria-hidden="true">${esc(t.icon || '📌')}</span>
                    </div>
                    <div class="gloss-entry-titles">
                      <div class="gloss-entry-cat-row mono">
                        <span class="gloss-cat-chip">${esc(t.category_label)}</span>
                        <span class="gloss-entry-en">${esc(t.en)}</span>
                      </div>
                      <h3 class="gloss-entry-term">${esc(t.term)}</h3>
                    </div>
                  </div>
                  <div class="gloss-analogy-box">
                    <strong>일상 비유:</strong> ${esc(t.analogy)}
                  </div>
                  ${
                    t.diagram_svg
                      ? `<figure class="gloss-diagram-wrap">
                          <a href="${relatedDeck ? `./deck.html?id=${encodeURIComponent(relatedDeck.id)}` : '#'}" aria-label="${esc(t.term)} 비유 도식 크게 보기">
                            <img src="${esc(t.diagram_svg)}" alt="${esc(t.term)} 일상 비유 도식" loading="lazy" width="960" height="540" />
                          </a>
                        </figure>`
                      : ''
                  }
                  <p class="gloss-meaning-text"><strong>쉬운 뜻:</strong> ${esc(t.meaning)}</p>
                  <div class="gloss-usage-box">
                    <strong>HeroCraft 실제 사용처:</strong> ${esc(t.herocraft_usage)}
                  </div>
                  <div class="gloss-entry-foot mono">
                    <button type="button" class="read-toggle-btn" data-term-id="${esc(t.id)}">미니 카드로 보기</button>
                    ${
                      relatedDeck
                        ? `<a class="gloss-deck-link" href="./deck.html?id=${encodeURIComponent(relatedDeck.id)}">관련 덱 (${esc(relatedDeck.step_code)}) →</a>`
                        : '<span class="gloss-entry-en">BioForge 공식 용어</span>'
                    }
                  </div>
                </article>
              `;
            })
            .join('')}</div>`
        : '<div class="hub-empty"><strong>검색 결과가 없어요.</strong><br/>다른 한글·영어 키워드나 \'전체\' 카테고리를 눌러 보세요!</div>';

      contentEl.innerHTML = overviewHtml + cardsHtml;

      contentEl.querySelectorAll('[data-gcat-card]').forEach((btn) => {
        btn.addEventListener('click', () => {
          const clicked = btn.getAttribute('data-gcat-card');
          glossaryCat = glossaryCat === clicked ? 'all' : clicked;
          highlightTermId = '';
          renderGlossaryCatPills();
          renderGlossaryView();
        });
      });

      if (highlightTermId) {
        const target = document.getElementById(`gloss-term-${highlightTermId}`);
        if (target) {
          requestAnimationFrame(() => target.scrollIntoView({ behavior: 'smooth', block: 'center' }));
        }
      }
    };

    const draw = () => {
      updateProgressUI();
      if (activeTab === 'glossary') {
        renderGlossaryView();
        return;
      }

      if (!contentEl) return;
      const readSet = getReadSet();
      const q = (searchInput ? searchInput.value : '').trim().toLowerCase();

      if (activeTab === 'papers') {
        if (roadmapWrap) roadmapWrap.innerHTML = '';
        const filtered = filterDecksByQuery(paperItems, q);

        if (resultEl) {
          resultEl.textContent = `LANDMARK PAPERS · ${filtered.length} / ${paperItems.length} DECKS (${
            sortMode === 'curriculum' ? '계보순' : '최신 추가순'
          })`;
        }

        if (!filtered.length) {
          contentEl.innerHTML =
            '<div class="hub-empty"><strong>조건에 맞는 논문 브리핑이 없어요.</strong><br/>검색어를 지워 다시 확인해 보세요.</div>';
          return;
        }

        if (sortMode === 'latest') {
          const sorted = sortLatest(filtered);
          contentEl.innerHTML = `<div class="hub-grid">${sorted.map((d) => renderDeckCardHtml(d, readSet)).join('')}</div>`;
        } else {
          const subtracks = (tracks.papers && tracks.papers.subtracks) || DEFAULT_TRACKS.papers.subtracks;
          contentEl.innerHTML = `<div class="lineage-stack">${subtracks
            .map((st) => {
              const subList = sortCurriculum(filtered.filter((d) => d.subtrack === st.id));
              const bodyHtml = subList.length
                ? `<div class="hub-grid">${subList.map((d) => renderDeckCardHtml(d, readSet)).join('')}</div>`
                : `<div class="lineage-empty-box">이 계보의 논문 브리핑을 EDU-3 논문 랩에서 준비하고 있어요. 곧 자동 연결됩니다!</div>`;
              return `
                <section class="lineage-section${st.id === 'game' ? ' is-game' : ''}" aria-label="${esc(st.title)}">
                  <div class="lineage-header">
                    <span class="lineage-kicker mono">${esc(st.icon)} LINEAGE TRACK ${st.id === 'ai' ? 'A' : 'B'} · ${subList.length}편</span>
                    <h2 class="lineage-title">${esc(st.title)}</h2>
                    <div class="lineage-flow-bar mono">${esc(st.lineage)}</div>
                    <p class="lineage-desc">${esc(st.desc)}</p>
                  </div>
                  ${bodyHtml}
                </section>
              `;
            })
            .join('')}</div>`;
        }
        bindImageFallbacks(contentEl);
        return;
      }

      // Track 1 (gamedev) or Track 2 (ai-harness)
      const trackDecks = activeTab === 'gamedev' ? gamedevItems : aiItems;
      const filtered = filterDecksByQuery(trackDecks, q);

      renderRoadmapStrip(activeTab, trackDecks, readSet);

      if (resultEl) {
        const trackLabel = activeTab === 'gamedev' ? 'GAMEDEV 6-STEP' : 'AI · MCP · HARNESS';
        resultEl.textContent = `${trackLabel} · ${filtered.length} / ${trackDecks.length} DECKS (${
          sortMode === 'curriculum' ? '커리큘럼 순서' : '최신 추가순'
        })`;
      }

      if (!filtered.length) {
        contentEl.innerHTML =
          '<div class="hub-empty"><strong>조건에 맞는 교과서 챕터가 없어요.</strong><br/>검색어를 초기화하거나 다른 트랙 탭을 눌러 보세요.</div>';
        return;
      }

      if (sortMode === 'latest') {
        const sorted = sortLatest(filtered);
        contentEl.innerHTML = `<div class="hub-grid">${sorted.map((d) => renderDeckCardHtml(d, readSet)).join('')}</div>`;
      } else {
        const sorted = sortCurriculum(filtered);
        contentEl.innerHTML = `<div class="textbook-list">${sorted
          .map((d, i) => renderChapterRowHtml(d, i, readSet))
          .join('')}</div>`;
      }
      bindImageFallbacks(contentEl);
    };

    // Event bindings
    tabBtns.forEach((btn) => {
      btn.addEventListener('click', () => {
        activeTab = btn.getAttribute('data-tab') || 'gamedev';
        highlightTermId = '';
        syncControlsUI();
        draw();
      });
    });

    sortBtns.forEach((btn) => {
      btn.addEventListener('click', () => {
        sortMode = btn.getAttribute('data-sort') || 'curriculum';
        syncControlsUI();
        draw();
      });
    });

    if (searchInput) searchInput.addEventListener('input', draw);
    if (glossSearchInput) {
      glossSearchInput.addEventListener('input', () => {
        highlightTermId = '';
        renderGlossaryView();
      });
    }

    if (glossCatPills) {
      glossCatPills.addEventListener('click', (ev) => {
        const btn = ev.target.closest('[data-gcat]');
        if (!btn) return;
        glossaryCat = btn.getAttribute('data-gcat') || 'all';
        highlightTermId = '';
        renderGlossaryCatPills();
        renderGlossaryView();
      });
    }

    if (contentEl) {
      contentEl.addEventListener('click', (ev) => {
        const toggleBtn = ev.target.closest('[data-toggle-read]');
        if (!toggleBtn) return;
        const deckId = toggleBtn.getAttribute('data-toggle-read');
        if (deckId) {
          toggleDeckRead(deckId);
          draw();
        }
      });
    }

    syncControlsUI();
    draw();
  }

  /* ==========================================================================
     SLIDE DECK VIEWER (deck.html)
     ========================================================================== */
  function renderVisualHtml(visual, slideTitle, baseDir) {
    if (!visual) return '';
    const capText = visual.caption || '';
    const srcLink = visual.source_url
      ? `<a class="visual-source-link mono" href="${esc(visual.source_url)}" target="_blank" rel="noopener">${esc(visual.source_label || '원문 보기 ↗')}</a>`
      : '';

    const annoHtml =
      Array.isArray(visual.annotations) && visual.annotations.length
        ? `<div class="visual-annotations">${visual.annotations
            .map(
              (a) =>
                `<span class="visual-anno-chip"><strong>${esc(a.num || a.marker || '•')} ${esc(a.label || '')}</strong> ${esc(a.desc || a.text || '')}</span>`
            )
            .join('')}</div>`
        : '';

    if (visual.type === 'compare') {
      const leftPath = resolveAssetPaths(visual.left_src, baseDir);
      const rightPath = resolveAssetPaths(visual.right_src, baseDir);
      return `
        <div class="visual-stage">
          <div class="visual-compare-grid">
            <div class="visual-compare-pane">
              <span class="compare-label mono">${esc(visual.left_label || 'HeroCraft 화면')}</span>
              <button type="button" class="visual-img-btn" data-zoom-src="${esc(leftPath.primary)}" data-zoom-cap="${esc(visual.left_label || slideTitle)}">
                ${imgTag(visual.left_src, visual.left_alt || slideTitle, baseDir, '')}
                <span class="zoom-hint mono">확대</span>
              </button>
            </div>
            <div class="visual-compare-pane">
              <span class="compare-label is-right mono">${esc(visual.right_label || '원리 비교')}</span>
              <button type="button" class="visual-img-btn" data-zoom-src="${esc(rightPath.primary)}" data-zoom-cap="${esc(visual.right_label || slideTitle)}">
                ${imgTag(visual.right_src, visual.right_alt || slideTitle, baseDir, '')}
                <span class="zoom-hint mono">확대</span>
              </button>
            </div>
          </div>
          ${annoHtml}
          <div class="visual-caption-bar">
            <span>${esc(capText)}</span>
            ${srcLink}
          </div>
        </div>
      `;
    }

    const mainPath = resolveAssetPaths(visual.src, baseDir);
    return `
      <div class="visual-stage">
        <button type="button" class="visual-img-btn" data-zoom-src="${esc(mainPath.primary)}" data-zoom-cap="${esc(capText || slideTitle)}">
          ${imgTag(visual.src, visual.alt || slideTitle, baseDir, '')}
          <span class="zoom-hint mono">크게 보기</span>
        </button>
        ${annoHtml}
        <div class="visual-caption-bar">
          <span>${esc(capText)}</span>
          ${srcLink}
        </div>
      </div>
    `;
  }

  function renderPaperBadgeHtml(paperInfo, positionLabel) {
    if (!paperInfo) return '';
    const metaPieces = [];
    if (paperInfo.title) metaPieces.push(paperInfo.title);
    if (paperInfo.year) metaPieces.push(`(${paperInfo.year})`);
    if (paperInfo.venue) metaPieces.push(`· ${paperInfo.venue}`);
    const linkHtml = paperInfo.url
      ? `<a class="paper-source-link mono" href="${esc(paperInfo.url)}" target="_blank" rel="noopener">${esc(paperInfo.arxiv_id || 'arXiv 원문')} ↗</a>`
      : paperInfo.arxiv_id
        ? `<span class="mono">${esc(paperInfo.arxiv_id)}</span>`
        : '';
    return `
      <div class="paper-source-badge mono" role="note" aria-label="논문 출처">
        <span>📄 ${positionLabel ? `${esc(positionLabel)} · ` : ''}${esc(metaPieces.join(' '))}</span>
        ${linkHtml}
      </div>
    `;
  }

  function renderDeck(appData, termPopup) {
    const { items, glossary } = appData;
    const scroller = document.getElementById('deck-scroller');
    const dotsWrap = document.getElementById('deck-dots');
    const prevBtn = document.getElementById('deck-prev');
    const nextBtn = document.getElementById('deck-next');
    const counter = document.getElementById('deck-counter');
    const badgeEl = document.getElementById('deck-top-badge');
    const titleEl = document.getElementById('deck-top-title');
    const backBtn = document.getElementById('deck-back-btn');
    const topNextBtn = document.getElementById('deck-top-next');
    const readToggleBtn = document.getElementById('deck-read-toggle');
    if (!scroller || !items.length) return;

    const params = new URLSearchParams(window.location.search);
    const reqId = params.get('id');
    const resolvedReqId = appData.resolveDeckId(reqId) || reqId;
    const deck = items.find((it) => it.id === resolvedReqId) || buildTrackReadingOrder(items)[0] || items[0];
    const { nextDeck, prevDeck } = resolveNeighbors(deck, items, appData.resolveDeckId);
    const isPaper = deck.track === 'papers';
    const isAi = deck.track === 'ai-harness';

    document.title = `${deck.badge} · ${deck.title} — BioForge 교육 자료실`;
    if (backBtn) {
      backBtn.href = `./?tab=${encodeURIComponent(deck.track)}`;
    }
    if (badgeEl) {
      badgeEl.textContent = deck.step_code || deck.badge;
      badgeEl.classList.toggle('is-paper', isPaper);
      badgeEl.classList.toggle('is-ai', isAi);
    }
    if (titleEl) {
      titleEl.textContent = deck.title;
    }
    if (topNextBtn) {
      if (nextDeck) {
        topNextBtn.href = `./deck.html?id=${encodeURIComponent(nextDeck.id)}`;
        topNextBtn.textContent = `다음: ${nextDeck.step_code} →`;
        topNextBtn.title = `다음 단계 이어서 읽기: ${nextDeck.title}`;
        topNextBtn.hidden = false;
      } else {
        topNextBtn.hidden = true;
      }
    }

    const syncReadPill = () => {
      if (!readToggleBtn) return;
      const isRead = getReadSet().has(deck.id);
      readToggleBtn.classList.toggle('is-read', isRead);
      readToggleBtn.setAttribute('aria-pressed', isRead ? 'true' : 'false');
      readToggleBtn.textContent = isRead ? '✓ 읽음 완료' : '○ 읽음 체크';
    };
    if (readToggleBtn) {
      readToggleBtn.addEventListener('click', () => {
        toggleDeckRead(deck.id);
        syncReadPill();
      });
    }
    syncReadPill();

    const slides = deck.slides || [];
    const miniGlossaryHtml = (deck.glossary || [])
      .slice(0, 3)
      .map(
        (g) => `
        <div class="glossary-card">
          <div class="glossary-head">
            <span class="glossary-icon" aria-hidden="true">${esc(g.icon || '📌')}</span>
            <span>${annotateTermsHtml(g.term, glossary)}</span>
          </div>
          <p class="glossary-desc">${esc(g.desc)}</p>
        </div>
      `
      )
      .join('');

    const hasExplicitSummary = slides.some((s) => Boolean(s.is_summary));

    scroller.innerHTML = slides
      .map((s, idx) => {
        const isLast = idx === slides.length - 1;
        const showSummaryBlock = Boolean(s.is_summary) || (isLast && !hasExplicitSummary);
        const isDark = idx % 2 === 1 && !showSummaryBlock;
        const whyBanner =
          s.why_banner || (idx === 0 && deck.why_know ? `💡 왜 알아야 하나요? ${deck.why_know}` : '');

        // Paper source badge: slide.source_paper (top & bottom) or deck.source_paper on slide 0 & last slide
        const slidePaper = s.source_paper || (idx === 0 ? deck.source_paper : null);
        const topPaperHtml = slidePaper ? renderPaperBadgeHtml(slidePaper, '논문 출처') : '';
        const bottomPaperSource = s.source_paper || (isLast ? deck.source_paper : null);
        const bottomPaperHtml =
          bottomPaperSource && (!s.visual || !s.visual.source_url)
            ? renderPaperBadgeHtml(bottomPaperSource, '원문 출처')
            : '';

        const titleHtml = annotateTermsHtml(s.title, glossary);
        const bodyHtml = annotateTermsHtml(s.body, glossary);
        const speechHtml = annotateTermsHtml(s.speech, glossary);
        const hasTermTip =
          titleHtml.includes('term-tip-btn') ||
          bodyHtml.includes('term-tip-btn') ||
          speechHtml.includes('term-tip-btn');

        const directorBoxHtml =
          showSummaryBlock && deck.director_prompt
            ? `
          <div class="director-cmd-box">
            <div class="director-cmd-content">
              <span class="director-cmd-label mono">DIRECTOR PROMPT // 총괄디렉터에게 바로 쓸 지시어 1줄</span>
              <p class="director-cmd-quote" id="director-prompt-text">“${esc(deck.director_prompt)}”</p>
            </div>
            <button type="button" class="copy-cmd-btn mono" id="copy-cmd-btn">지시어 복사</button>
          </div>
        `
            : '';

        const miniGlossaryWrap =
          showSummaryBlock && miniGlossaryHtml
            ? `<div class="glossary-grid" aria-label="미니 용어 사전">${miniGlossaryHtml}</div>`
            : '';

        const nextChapterHtml = isLast
          ? `
          <div class="next-chapter-box" aria-label="다음 단계 이어 읽기">
            <span class="next-chapter-kicker mono">NEXT CHAPTER · 책 넘기듯 이어 읽기</span>
            ${
              nextDeck
                ? `
              <a class="next-chapter-btn" href="./deck.html?id=${encodeURIComponent(nextDeck.id)}">
                <span>다음 단계 이어서 읽기 → [${esc(nextDeck.step_code)}] ${esc(nextDeck.title)}</span>
                <span class="next-chapter-arrow mono" aria-hidden="true">→</span>
              </a>
            `
                : `
              <a class="next-chapter-btn" href="./?tab=glossary">
                <span>전체 챕터 완독! 📖 그림 용어사전으로 복습하기</span>
                <span class="next-chapter-arrow mono" aria-hidden="true">→</span>
              </a>
            `
            }
            <div class="deck-next-row">
              ${
                prevDeck
                  ? `<a class="btn-chip" href="./deck.html?id=${encodeURIComponent(prevDeck.id)}">← 이전 편: ${esc(prevDeck.step_code)}</a>`
                  : ''
              }
              <a class="btn-chip" href="./?tab=${encodeURIComponent(deck.track)}">📚 교과서 목차</a>
              <a class="btn-chip" href="./?tab=glossary">📖 그림 용어사전 (${glossary.terms.length})</a>
            </div>
          </div>
        `
          : '';

        return `
          <section class="slide${isDark ? ' is-dark' : ''}${showSummaryBlock || isLast ? ' is-summary-slide' : ''}" aria-label="${idx + 1}번 슬라이드">
            <div class="slide-inner">
              <div class="slide-head">
                <span class="slide-kicker mono">${esc(s.kicker || `SLIDE 0${idx + 1}`)}</span>
                <span class="mono" style="font-size:11px;opacity:0.68;">${esc(deck.date)} · ${esc(deck.badge)}</span>
              </div>
              <h1 class="slide-title">${titleHtml}</h1>
              ${whyBanner ? `<div class="why-banner">${esc(whyBanner)}</div>` : ''}
              ${topPaperHtml}
              ${renderVisualHtml(s.visual, s.title, s._baseDir || deck._baseDir)}
              <p class="slide-body">${bodyHtml}</p>
              ${
                hasTermTip && idx === 0
                  ? '<div class="term-hint-strip mono">점선 밑줄이 그어진 용어를 누르면 쉬운 비유와 HeroCraft 사용처가 바로 뜹니다.</div>'
                  : ''
              }
              ${
                s.speech
                  ? `
                <div class="speech-bubble" role="note">
                  <span class="speech-tag mono">한 줄 요약</span>
                  <p class="speech-text">“${speechHtml}”</p>
                </div>
              `
                  : ''
              }
              ${bottomPaperHtml}
              ${directorBoxHtml}
              ${miniGlossaryWrap}
              ${nextChapterHtml}
            </div>
          </section>
        `;
      })
      .join('');

    bindImageFallbacks(scroller);

    // Build dots
    const slideEls = Array.from(scroller.querySelectorAll('.slide'));
    if (dotsWrap) {
      dotsWrap.innerHTML = slideEls
        .map(
          (_, i) =>
            `<button type="button" class="deck-dot${i === 0 ? ' is-active' : ''}" aria-label="${i + 1}번 슬라이드"></button>`
        )
        .join('');
    }
    const dotEls = Array.from(document.querySelectorAll('.deck-dot'));

    let currentIdx = 0;
    const setActive = (idx) => {
      currentIdx = Math.max(0, Math.min(slideEls.length - 1, idx));
      if (counter) {
        counter.textContent = `${String(currentIdx + 1).padStart(2, '0')} / ${String(slideEls.length).padStart(2, '0')}`;
      }
      dotEls.forEach((dot, i) => {
        dot.classList.toggle('is-active', i === currentIdx);
        dot.setAttribute('aria-current', i === currentIdx ? 'true' : 'false');
      });
      if (prevBtn) prevBtn.disabled = currentIdx === 0;
      if (nextBtn) nextBtn.disabled = currentIdx === slideEls.length - 1;

      // Auto-mark deck as read upon reaching the final slide
      if (slideEls.length > 0 && currentIdx === slideEls.length - 1) {
        if (markDeckRead(deck.id)) syncReadPill();
      }
    };

    const goTo = (idx) => {
      const clamped = Math.max(0, Math.min(slideEls.length - 1, idx));
      slideEls[clamped].scrollIntoView({ behavior: 'smooth', block: 'start' });
      setActive(clamped);
    };

    if ('IntersectionObserver' in window) {
      const io = new IntersectionObserver(
        (entries) => {
          entries.forEach((entry) => {
            if (entry.isIntersecting && entry.intersectionRatio >= 0.5) {
              const i = slideEls.indexOf(entry.target);
              if (i >= 0) setActive(i);
            }
          });
        },
        { root: scroller, threshold: [0.55] }
      );
      slideEls.forEach((s) => io.observe(s));
    }

    dotEls.forEach((dot, i) => dot.addEventListener('click', () => goTo(i)));
    if (prevBtn) prevBtn.addEventListener('click', () => goTo(currentIdx - 1));
    if (nextBtn) nextBtn.addEventListener('click', () => goTo(currentIdx + 1));

    // Copy Director Prompt
    const copyBtn = document.getElementById('copy-cmd-btn');
    if (copyBtn && deck.director_prompt) {
      copyBtn.addEventListener('click', async () => {
        try {
          if (navigator.clipboard && navigator.clipboard.writeText) {
            await navigator.clipboard.writeText(deck.director_prompt);
          } else {
            const ta = document.createElement('textarea');
            ta.value = deck.director_prompt;
            document.body.appendChild(ta);
            ta.select();
            document.execCommand('copy');
            document.body.removeChild(ta);
          }
          copyBtn.textContent = '✓ 복사됨! 총괄에게 붙여넣기';
          copyBtn.classList.add('is-copied');
          setTimeout(() => {
            copyBtn.textContent = '지시어 복사';
            copyBtn.classList.remove('is-copied');
          }, 2200);
        } catch (_) {
          copyBtn.textContent = '직접 드래그해 복사해 주세요';
        }
      });
    }

    // Lightbox zoom
    const lb = document.getElementById('img-lightbox');
    const lbImg = document.getElementById('img-lightbox-img');
    const lbCap = document.getElementById('img-lightbox-cap');
    const lbClose = document.getElementById('img-lightbox-close');

    const closeLb = () => {
      if (lb) lb.hidden = true;
    };
    scroller.querySelectorAll('[data-zoom-src]').forEach((btn) => {
      btn.addEventListener('click', () => {
        if (!lb || !lbImg) return;
        const innerImg = btn.querySelector('img');
        lbImg.src = (innerImg && innerImg.currentSrc) || btn.getAttribute('data-zoom-src') || '';
        lbImg.alt = btn.getAttribute('data-zoom-cap') || '';
        if (lbCap) lbCap.textContent = btn.getAttribute('data-zoom-cap') || '';
        lb.hidden = false;
      });
    });
    if (lbClose) lbClose.addEventListener('click', closeLb);
    if (lb) {
      lb.addEventListener('click', (ev) => {
        if (ev.target === lb) closeLb();
      });
    }

    document.addEventListener('keydown', (ev) => {
      if (termPopup && termPopup.isOpen()) return;
      if (lb && !lb.hidden) {
        if (ev.key === 'Escape') closeLb();
        return;
      }
      if (ev.key === 'ArrowRight' || ev.key === 'ArrowDown' || ev.key === 'PageDown') {
        ev.preventDefault();
        goTo(currentIdx + 1);
      } else if (ev.key === 'ArrowLeft' || ev.key === 'ArrowUp' || ev.key === 'PageUp') {
        ev.preventDefault();
        goTo(currentIdx - 1);
      }
    });

    setActive(0);
  }

  async function init() {
    const appData = await loadAllData();
    const termPopup = createTermPopupController(appData);
    const page = document.body.getAttribute('data-page');
    if (page === 'deck') {
      renderDeck(appData, termPopup);
    } else {
      renderHub(appData);
    }
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }
})();
