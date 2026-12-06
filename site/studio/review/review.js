(() => {
  'use strict';

  const STORAGE_KEY = 'bf_review_picks_v1';
  const SFX_URL = '../../data/sfx_audition.json';
  const DECK_URL = '../../data/review_deck.json';
  const REELS_URL = '../../data/reels_showcase.json';
  const IDEA_API_DEFAULT = 'https://emped-relay.onrender.com';

  const FOUNDERS = {
    junghyuk: { id: 'junghyuk', short: '임정혁', full: '임정혁 · 공동창업자' },
    jungwon: { id: 'jungwon', short: '우정원', full: '우정원 · 공동창업자' }
  };

  const CHOICE_LABELS = {
    adopt: '채택 ✅',
    hold: '보류 ⏸',
    drop: '탈락 ❌'
  };

  const DEFAULT_STATUS_MAP = {
    adopted: { label: '채택됨 🟢', cls: 'is-adopted', cardCls: 'is-adopted-default' },
    pending: { label: '선정 대기 🟡', cls: 'is-pending', cardCls: 'is-pending-default' },
    hold: { label: '보류 ⚪', cls: 'is-hold', cardCls: 'is-hold-default' }
  };

  let state = loadState();
  let sfxItems = [];
  let sfxById = new Map();
  let sfxPresets = [];
  let reviewDeck = null;
  let allItemTitles = new Map();
  let activeAudioCat = 'all';
  let activeMotionCat = 'all';

  // Single-track HTMLAudio playback state (auto-stops previous track / BGM)
  let currentHtmlAudio = null;
  let currentPlayingId = null;

  // WebAudio 3-Layer Mixer Engine
  let audioCtx = null;
  const decodedBuffers = new Map();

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

  function clearNode(node) {
    if (!node) return;
    while (node.firstChild) node.removeChild(node.firstChild);
  }

  function normalizeHref(rawPath) {
    const raw = String(rawPath || '').trim();
    if (!raw) return '';
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    if (raw.startsWith('../../')) return raw;
    if (raw.startsWith('../')) return `../../${raw.slice(3)}`;
    if (raw.startsWith('./')) return `../../${raw.slice(2)}`;
    return `../../${raw.replace(/^\/+/, '')}`;
  }

  function loadState() {
    try {
      const raw = window.localStorage.getItem(STORAGE_KEY);
      if (raw) {
        const parsed = JSON.parse(raw);
        if (parsed && typeof parsed === 'object') {
          return {
            activeFounder: parsed.activeFounder === 'jungwon' ? 'jungwon' : 'junghyuk',
            picks: parsed.picks && typeof parsed.picks === 'object' ? parsed.picks : {},
            comments: Array.isArray(parsed.comments) ? parsed.comments : []
          };
        }
      }
    } catch (_err) {
      // ignore storage errors
    }
    return { activeFounder: 'junghyuk', picks: {}, comments: [] };
  }

  function saveState() {
    try {
      window.localStorage.setItem(STORAGE_KEY, JSON.stringify(state));
    } catch (_err) {
      // ignore quota errors
    }
  }

  let toastTimer = null;
  function showToast(msg) {
    const elToast = document.getElementById('sticky-toast');
    if (!elToast) return;
    elToast.textContent = msg;
    elToast.hidden = false;
    if (toastTimer) window.clearTimeout(toastTimer);
    toastTimer = window.setTimeout(() => {
      elToast.hidden = true;
    }, 2600);
  }

  async function copyText(text) {
    try {
      if (navigator.clipboard && typeof navigator.clipboard.writeText === 'function') {
        await navigator.clipboard.writeText(text);
        return true;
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
      return Boolean(ok);
    } catch (_err2) {
      return false;
    }
  }

  function getItemPick(itemId, founderId) {
    const rec = state.picks[itemId];
    return rec && rec[founderId] ? rec[founderId] : null;
  }

  function togglePick(itemId, choice) {
    const fId = state.activeFounder;
    if (!state.picks[itemId]) {
      state.picks[itemId] = { junghyuk: null, jungwon: null };
    }
    const prev = state.picks[itemId][fId];
    state.picks[itemId][fId] = prev === choice ? null : choice;
    saveState();
    refreshAllPickWidgets();
    updateCounters();
    const title = allItemTitles.get(itemId) || itemId;
    const statusLabel = state.picks[itemId][fId]
      ? CHOICE_LABELS[state.picks[itemId][fId]]
      : '판정 해제';
    showToast(`${FOUNDERS[fId].full} · [${title}] → ${statusLabel}`);
  }

  function buildPickBlock(itemId) {
    const wrap = el('div', { className: 'pick-block', 'data-pick-item': itemId });
    const badges = el('div', { className: 'founder-badges-row' });
    ['junghyuk', 'jungwon'].forEach((fId) => {
      const p = el('span', { className: 'founder-status-pill', 'data-badge-founder': fId });
      badges.appendChild(p);
    });

    const row = el('div', { className: 'pick-btn-row', role: 'group', 'aria-label': '선정 판정 버튼' });
    [
      ['adopt', '채택 ✅'],
      ['hold', '보류 ⏸'],
      ['drop', '탈락 ❌']
    ].forEach(([choice, label]) => {
      const btn = el('button', { type: 'button', className: 'pick-btn', 'data-choice': choice }, label);
      btn.addEventListener('click', () => togglePick(itemId, choice));
      row.appendChild(btn);
    });

    wrap.append(badges, row);
    syncSinglePickBlock(wrap);
    return wrap;
  }

  function syncSinglePickBlock(block) {
    const itemId = block.getAttribute('data-pick-item');
    if (!itemId) return;
    const fActive = state.activeFounder;
    const activeChoice = getItemPick(itemId, fActive);

    block.querySelectorAll('.founder-status-pill').forEach((pill) => {
      const fId = pill.getAttribute('data-badge-founder');
      const val = getItemPick(itemId, fId);
      pill.classList.remove('is-adopt', 'is-hold', 'is-drop');
      if (val) {
        pill.classList.add(`is-${val}`);
        pill.textContent = `${FOUNDERS[fId].short}: ${CHOICE_LABELS[val]}`;
      } else {
        pill.textContent = `${FOUNDERS[fId].short}: 미정`;
      }
    });

    block.querySelectorAll('.pick-btn').forEach((btn) => {
      const ch = btn.getAttribute('data-choice');
      const selected = activeChoice === ch;
      btn.classList.toggle('is-selected', selected);
      btn.setAttribute('aria-pressed', selected ? 'true' : 'false');
    });
  }

  function refreshAllPickWidgets() {
    document.querySelectorAll('.pick-block[data-pick-item]').forEach(syncSinglePickBlock);
  }

  function updateCounters() {
    const fId = state.activeFounder;
    let adopt = 0;
    let hold = 0;
    let drop = 0;
    Object.values(state.picks).forEach((rec) => {
      if (!rec) return;
      if (rec[fId] === 'adopt') adopt += 1;
      else if (rec[fId] === 'hold') hold += 1;
      else if (rec[fId] === 'drop') drop += 1;
    });
    const elA = document.getElementById('cnt-adopt');
    const elH = document.getElementById('cnt-hold');
    const elD = document.getElementById('cnt-drop');
    if (elA) elA.textContent = String(adopt);
    if (elH) elH.textContent = String(hold);
    if (elD) elD.textContent = String(drop);
  }

  function syncFounderSwitchers() {
    document.querySelectorAll('.founder-btn[data-founder]').forEach((btn) => {
      const isAct = btn.getAttribute('data-founder') === state.activeFounder;
      btn.classList.toggle('is-active', isAct);
      btn.setAttribute('aria-pressed', isAct ? 'true' : 'false');
    });
    document.querySelectorAll('#comment-author-chips .chip-btn').forEach((btn) => {
      const isAct = btn.getAttribute('data-comment-founder') === state.activeFounder;
      btn.classList.toggle('is-selected', isAct);
    });
    refreshAllPickWidgets();
    updateCounters();
  }

  function buildExportPayload() {
    const entries = [];
    Object.entries(state.picks).forEach(([id, rec]) => {
      if (!rec || (!rec.junghyuk && !rec.jungwon)) return;
      entries.push({
        id,
        title: allItemTitles.get(id) || id,
        junghyuk: rec.junghyuk || null,
        jungwon: rec.jungwon || null
      });
    });
    return {
      exported_at: new Date().toISOString(),
      active_reviewer: FOUNDERS[state.activeFounder].full,
      total_reviewed_items: entries.length,
      picks: entries,
      comments: state.comments
    };
  }

  function formatPicksMarkdown() {
    const payload = buildExportPayload();
    const lines = [
      `# BioForge × HeroCraft 시사 · 선정 결과 (${new Date().toLocaleString('ko-KR')})`,
      ''
    ];
    if (payload.picks.length === 0) {
      lines.push('- 아직 선정 판정이 기록되지 않았습니다.');
    } else {
      payload.picks.forEach((p) => {
        const jh = p.junghyuk ? CHOICE_LABELS[p.junghyuk] : '미정';
        const jw = p.jungwon ? CHOICE_LABELS[p.jungwon] : '미정';
        lines.push(`- [${p.title}] (\`${p.id}\`) — 임정혁: ${jh} | 우정원: ${jw}`);
      });
    }
    if (payload.comments.length > 0) {
      lines.push('', '## 공동창업자 코멘트');
      payload.comments.slice(0, 20).forEach((c) => {
        lines.push(`- [${c.topic}] ${c.author} (${c.time}): ${c.text}`);
      });
    }
    return lines.join('\n');
  }

  /* ==========================================================================
     Board 1: WebAudio 3-Layer Hit Mix Tester + 39-Track Audio Wall
     ========================================================================== */

  function ensureAudioContext() {
    if (!audioCtx) {
      const Ctx = window.AudioContext || window.webkitAudioContext;
      if (!Ctx) return null;
      audioCtx = new Ctx();
    }
    if (audioCtx.state === 'suspended') {
      audioCtx.resume().catch(() => {});
    }
    const pill = document.getElementById('mixer-status-pill');
    if (pill) {
      pill.textContent = `WebAudio 활성 (${audioCtx.sampleRate}Hz)`;
      pill.classList.add('is-live');
    }
    return audioCtx;
  }

  async function loadAudioBuffer(ctx, url) {
    if (decodedBuffers.has(url)) return decodedBuffers.get(url);
    const res = await fetch(url);
    if (!res.ok) throw new Error(`HTTP ${res.status} (${url})`);
    const arr = await res.arrayBuffer();
    const buf = await ctx.decodeAudioData(arr);
    decodedBuffers.set(url, buf);
    return buf;
  }

  function flashSlot(slotId, delayMs) {
    const node = document.getElementById(slotId);
    if (!node) return;
    window.setTimeout(() => {
      node.classList.add('is-firing');
      window.setTimeout(() => node.classList.remove('is-firing'), 170);
    }, delayMs);
  }

  async function playThreeLayerMix(whooshId, snapId, thudId, labelNote) {
    stopSingleTrack();
    const ctx = ensureAudioContext();
    const readout = document.getElementById('mixer-readout');
    if (!ctx) {
      if (readout) readout.textContent = '이 브라우저는 WebAudio AudioContext를 지원하지 않습니다.';
      return;
    }

    const wItem = sfxById.get(whooshId);
    const sItem = sfxById.get(snapId);
    const tItem = sfxById.get(thudId);
    if (!wItem || !sItem || !tItem) {
      if (readout) readout.textContent = '3겹 음원 목록을 불러오는 중입니다.';
      return;
    }

    if (readout) readout.textContent = `디코딩 중… ${labelNote || '커스텀 3겹 믹스'}`;
    try {
      const [wBuf, sBuf, tBuf] = await Promise.all([
        loadAudioBuffer(ctx, normalizeHref(wItem.file)),
        loadAudioBuffer(ctx, normalizeHref(sItem.file)),
        loadAudioBuffer(ctx, normalizeHref(tItem.file))
      ]);

      const randPitchOn = Boolean(
        document.getElementById('mixer-random-pitch') &&
          document.getElementById('mixer-random-pitch').checked
      );
      const pickRate = () => (randPitchOn ? 0.92 + Math.random() * 0.16 : 1.0);
      const rW = pickRate();
      const rS = pickRate();
      const rT = pickRate();

      const t0 = ctx.currentTime + 0.025;
      const scheduleLayer = (buffer, offsetSec, gainVal, rate) => {
        const src = ctx.createBufferSource();
        src.buffer = buffer;
        src.playbackRate.value = rate;
        const gain = ctx.createGain();
        gain.gain.setValueAtTime(gainVal, t0 + offsetSec);
        src.connect(gain);
        gain.connect(ctx.destination);
        src.start(t0 + offsetSec);
      };

      // Exact spec: Whoosh 0ms (-6dB = 0.50), Snap +60ms (0dB = 1.00), Thud +75ms (-2dB = 0.79)
      scheduleLayer(wBuf, 0.0, 0.5, rW);
      scheduleLayer(sBuf, 0.06, 1.0, rS);
      scheduleLayer(tBuf, 0.075, 0.79, rT);

      flashSlot('slot-whoosh', 10);
      flashSlot('slot-snap', 70);
      flashSlot('slot-thud', 85);

      if (readout) {
        readout.textContent =
          `▶ 재생: ${labelNote || '커스텀 3겹'} | L1 ${wItem.filename} (${rW.toFixed(2)}×) + L2 ${sItem.filename} (${rS.toFixed(2)}×) + L3 ${tItem.filename} (${rT.toFixed(2)}×)`;
      }
    } catch (err) {
      if (readout) readout.textContent = `3겹 재생 실패: ${err && err.message ? err.message : err}`;
    }
  }

  function populateMixerSelects() {
    const selW = document.getElementById('select-whoosh');
    const selS = document.getElementById('select-snap');
    const selT = document.getElementById('select-thud');
    if (!selW || !selS || !selT) return;

    const fillSelect = (sel, list, defaultId) => {
      clearNode(sel);
      list.forEach((item) => {
        const opt = el('option', { value: item.id }, `${item.label} (${item.duration_sec.toFixed(2)}s)`);
        if (item.id === defaultId) opt.selected = true;
        sel.appendChild(opt);
      });
    };

    const whooshes = sfxItems.filter((i) => i.category === 'whoosh' || i.mixer_role === 'whoosh');
    const snaps = sfxItems.filter((i) => i.category === 'snap' || i.category === 'slash' || i.category === 'guard');
    const thuds = sfxItems.filter((i) => i.category === 'thud' || i.category === 'reaction' || i.mixer_role === 'thud');

    fillSelect(selW, whooshes, 'mat_fist_whoosh_01');
    fillSelect(selS, snaps, 'mat_fist_hit_01');
    fillSelect(selT, thuds, 'mat_fist_heavy_01');
  }

  function stopSingleTrack() {
    if (currentHtmlAudio) {
      try {
        currentHtmlAudio.pause();
        currentHtmlAudio.currentTime = 0;
      } catch (_err) {
        // ignore
      }
      currentHtmlAudio = null;
    }
    currentPlayingId = null;
    document.querySelectorAll('.audio-card.is-playing').forEach((c) => c.classList.remove('is-playing'));
    document.querySelectorAll('.audio-play-btn.is-playing').forEach((b) => {
      b.classList.remove('is-playing');
      b.textContent = '▶ 재생';
      b.setAttribute('aria-pressed', 'false');
    });
    const stopAllBtn = document.getElementById('btn-audio-stop-all');
    if (stopAllBtn) stopAllBtn.hidden = true;
  }

  function playSingleTrack(item, cardEl, btnEl) {
    const wasSame = currentPlayingId === item.id;
    stopSingleTrack();
    const nowText = document.getElementById('audio-now-text');
    const stopAllBtn = document.getElementById('btn-audio-stop-all');
    if (wasSame) {
      if (nowText) nowText.textContent = `정지됨 · ${item.label}`;
      return;
    }

    const audio = new Audio(normalizeHref(item.file));
    currentHtmlAudio = audio;
    currentPlayingId = item.id;

    if (cardEl) cardEl.classList.add('is-playing');
    if (btnEl) {
      btnEl.classList.add('is-playing');
      btnEl.textContent = '■ 정지';
      btnEl.setAttribute('aria-pressed', 'true');
    }
    if (stopAllBtn) stopAllBtn.hidden = false;
    if (nowText) {
      nowText.textContent = `■ 재생 중 · ${item.label} (${item.filename} · ${Number(item.duration_sec).toFixed(2)}s · ${item.license})`;
    }

    audio.addEventListener('ended', () => {
      if (currentHtmlAudio !== audio) return;
      stopSingleTrack();
      if (nowText) nowText.textContent = `청음 완료 · ${item.label}`;
    });
    audio.addEventListener('error', () => {
      if (currentHtmlAudio !== audio) return;
      stopSingleTrack();
      if (nowText) nowText.textContent = `재생 실패 · ${item.filename}`;
    });

    const p = audio.play();
    if (p && typeof p.catch === 'function') {
      p.catch((err) => {
        if (err && err.name === 'AbortError') return;
        stopSingleTrack();
        if (nowText) nowText.textContent = `재생 차단 또는 오류 · ${item.filename}`;
      });
    }
  }

  function updateAudioCategoryTabCounts() {
    const counts = { all: sfxItems.length };
    sfxItems.forEach((it) => {
      counts[it.category] = (counts[it.category] || 0) + 1;
    });
    document.querySelectorAll('#audio-filter-tabs .filter-tab').forEach((tab) => {
      const cat = tab.getAttribute('data-audio-cat');
      const baseLabel = tab.textContent.replace(/\s*\(\d+\)\s*$/, '');
      const n = counts[cat] || 0;
      tab.textContent = `${baseLabel} (${n})`;
    });
  }

  function renderAudioWall() {
    const grid = document.getElementById('audio-wall-grid');
    if (!grid) return;
    clearNode(grid);

    const visible =
      activeAudioCat === 'all'
        ? sfxItems
        : sfxItems.filter((item) => item.category === activeAudioCat);

    visible.forEach((item) => {
      const card = el('article', { className: 'audio-card', 'data-track-id': item.id });
      const top = el('div', { className: 'audio-card-top' });
      const playBtn = el(
        'button',
        {
          type: 'button',
          className: 'audio-play-btn mono',
          'aria-pressed': currentPlayingId === item.id ? 'true' : 'false'
        },
        currentPlayingId === item.id ? '■ 정지' : '▶ 재생'
      );
      if (currentPlayingId === item.id) {
        card.classList.add('is-playing');
        playBtn.classList.add('is-playing');
      }
      playBtn.addEventListener('click', () => playSingleTrack(item, card, playBtn));

      const titles = el('div', { className: 'audio-card-titles' });
      titles.append(
        el('h3', { className: 'audio-card-name' }, item.label),
        el('p', { className: 'audio-card-role' }, item.role || item.filename)
      );
      top.append(playBtn, titles);

      const meta = el('div', { className: 'audio-card-meta mono' });
      const stInfo = DEFAULT_STATUS_MAP[item.default_status] || DEFAULT_STATUS_MAP.pending;
      meta.append(
        el('span', { className: 'dur-badge' }, `${Number(item.duration_sec || 0).toFixed(2)}s`),
        el('span', { className: `status-badge ${stInfo.cls}` }, stInfo.label),
        el('span', { className: 'source-tag', title: `${item.source_pack} (${item.license})` }, `${item.license} · ${item.source_pack}`)
      );

      card.append(top, meta, buildPickBlock(item.id));
      grid.appendChild(card);
    });
  }

  /* ==========================================================================
     Board 2 & 3: Motion Reel Gallery + VFX Audition Deck
     ========================================================================== */

  function buildVideoReviewCard(item, showCategoryBadge) {
    const stInfo = DEFAULT_STATUS_MAP[item.default_status] || DEFAULT_STATUS_MAP.pending;
    const card = el('article', {
      className: `media-review-card ${stInfo.cardCls}`,
      'data-media-id': item.id
    });

    const shell = el('div', { className: 'media-shell is-16x9' });
    const reduced = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    const video = el('video', {
      className: 'review-video',
      loop: '',
      muted: '',
      playsinline: '',
      preload: 'metadata',
      poster: normalizeHref(item.poster || '../../assets/clips/studio_after_3s.jpg'),
      'aria-label': item.title
    });
    if (!reduced) video.setAttribute('autoplay', '');
    const src = el('source', { src: normalizeHref(item.video), type: 'video/mp4' });
    video.appendChild(src);

    const fallback = el('div', { className: 'video-fallback-overlay', hidden: '' });
    fallback.append(
      el('span', { className: 'mono' }, 'CLIP SYNC PENDING'),
      el('strong', {}, `${String(item.video || '').split('/').pop()} 클립 녹화 동기화 대기 중`),
      el('span', {}, '녹화 완료 후 자동 루프 재생됩니다.')
    );

    const markMissing = () => {
      fallback.hidden = false;
    };
    src.addEventListener('error', markMissing);
    video.addEventListener('error', markMissing);
    video.addEventListener('loadeddata', () => {
      fallback.hidden = true;
    });
    video.addEventListener('click', () => {
      if (video.paused) video.play().catch(() => {});
      else video.pause();
    });

    shell.append(video, fallback);

    const body = el('div', { className: 'media-card-body' });
    const head = el('div', { className: 'media-card-head' });
    head.append(
      el('h3', { className: 'media-card-title' }, item.title),
      el('span', { className: `status-badge ${stInfo.cls}` }, stInfo.label)
    );

    const metaRow = el('div', { className: 'media-meta-row mono' });
    if (showCategoryBadge && item.category_label) {
      metaRow.appendChild(el('span', { className: 'dur-badge' }, item.category_label));
    } else if (item.badge) {
      metaRow.appendChild(el('span', { className: 'dur-badge' }, item.badge));
    }
    metaRow.appendChild(
      el('span', { className: 'source-tag' }, `${item.source || ''} · ${item.license || 'CC0 1.0'}`)
    );
    if (item.ref_url) {
      metaRow.appendChild(
        el(
          'a',
          {
            className: 'sha-link',
            href: item.ref_url,
            target: '_blank',
            rel: 'noopener'
          },
          item.ref_label || '원본 팩 ↗'
        )
      );
    }

    body.append(
      head,
      metaRow,
      el('p', { className: 'media-card-summary' }, item.summary || ''),
      buildPickBlock(item.id)
    );
    card.append(shell, body);
    return card;
  }

  function renderMotionBoard() {
    const grid = document.getElementById('motion-cards-grid');
    if (!grid || !reviewDeck || !Array.isArray(reviewDeck.motions)) return;
    clearNode(grid);

    const list =
      activeMotionCat === 'all'
        ? reviewDeck.motions
        : reviewDeck.motions.filter(
            (m) => Array.isArray(m.categories) && m.categories.includes(activeMotionCat)
          );

    list.forEach((m) => grid.appendChild(buildVideoReviewCard(m, true)));
  }

  function renderVfxBoard() {
    const grid = document.getElementById('vfx-cards-grid');
    if (!grid || !reviewDeck || !Array.isArray(reviewDeck.vfx)) return;
    clearNode(grid);
    reviewDeck.vfx.forEach((v) => grid.appendChild(buildVideoReviewCard(v, false)));
  }

  function setupSectionVideoToggle(btnId, containerId) {
    const btn = document.getElementById(btnId);
    const wrap = document.getElementById(containerId);
    if (!btn || !wrap) return;
    let paused = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    const sync = () => {
      btn.setAttribute('aria-pressed', paused ? 'true' : 'false');
      btn.classList.toggle('is-paused', paused);
      btn.textContent = paused ? '▶ 전체 재생' : '전체 일시정지';
      wrap.querySelectorAll('video').forEach((v) => {
        if (paused) v.pause();
        else v.play().catch(() => {});
      });
    };
    btn.addEventListener('click', () => {
      paused = !paused;
      sync();
    });
    sync();
  }

  /* ==========================================================================
     Board 4: 10s Combat + Lightbox + Equal Co-Founders Comment Box
     ========================================================================== */

  function setupBoard4AndLightbox() {
    // Mount static pick widgets (Board 4 & Board 5)
    document.querySelectorAll('.pick-widget-host[data-pick-host]').forEach((host) => {
      const id = host.getAttribute('data-pick-host');
      if (!id) return;
      clearNode(host);
      host.appendChild(buildPickBlock(id));
    });

    // 10s Combat clip fallback & loop toggle
    const c10 = document.getElementById('combat-10s-video');
    const c10Fallback = document.getElementById('combat-10s-fallback');
    const c10LoopBtn = document.getElementById('btn-combat10-loop');
    if (c10) {
      const srcEl = c10.querySelector('source');
      const onErr = () => {
        if (c10Fallback) c10Fallback.hidden = false;
      };
      if (srcEl) srcEl.addEventListener('error', onErr);
      c10.addEventListener('error', onErr);
      c10.addEventListener('loadeddata', () => {
        if (c10Fallback) c10Fallback.hidden = true;
      });
      if (c10LoopBtn) {
        c10LoopBtn.addEventListener('click', () => {
          const nextLoop = !c10.loop;
          c10.loop = nextLoop;
          c10.muted = nextLoop;
          c10LoopBtn.setAttribute('aria-pressed', nextLoop ? 'true' : 'false');
          c10LoopBtn.textContent = nextLoop ? '자동 반복 음소거 ON' : '수동 재생 (음성 허용)';
        });
      }
    }

    // Native <dialog> 1080p still lightbox
    const dlg = document.getElementById('review-lightbox');
    const lbImg = document.getElementById('review-lb-img');
    const lbTitle = document.getElementById('review-lb-title');
    const lbCaption = document.getElementById('review-lb-caption');
    const lbClose = document.getElementById('review-lb-close');

    document.querySelectorAll('[data-zoom-src]').forEach((trigger) => {
      trigger.addEventListener('click', () => {
        if (!dlg || !lbImg) return;
        lbImg.src = trigger.getAttribute('data-zoom-src') || '';
        if (lbTitle) lbTitle.textContent = trigger.getAttribute('data-zoom-title') || '원본 보기';
        if (lbCaption) lbCaption.textContent = trigger.getAttribute('data-zoom-caption') || '';
        if (typeof dlg.showModal === 'function') dlg.showModal();
      });
    });

    if (lbClose && dlg) {
      lbClose.addEventListener('click', () => dlg.close());
      dlg.addEventListener('click', (ev) => {
        if (ev.target === dlg) dlg.close();
      });
    }

    // Equal Co-Founders Comment Recorder
    const form = document.getElementById('review-comment-form');
    const textarea = document.getElementById('review-comment-input');
    const listEl = document.getElementById('review-comment-list');
    const feedback = document.getElementById('comment-feedback');
    const copyBtn = document.getElementById('btn-copy-comments');
    const bridgeBtn = document.getElementById('btn-send-bridge');

    let selectedTopic = '오디오·타격음';

    document.querySelectorAll('#comment-author-chips .chip-btn').forEach((btn) => {
      btn.addEventListener('click', () => {
        const fId = btn.getAttribute('data-comment-founder');
        if (fId === 'junghyuk' || fId === 'jungwon') {
          state.activeFounder = fId;
          saveState();
          syncFounderSwitchers();
        }
      });
    });

    document.querySelectorAll('#comment-topic-chips .chip-btn').forEach((btn) => {
      btn.addEventListener('click', () => {
        selectedTopic = btn.getAttribute('data-topic') || '오디오·타격음';
        document
          .querySelectorAll('#comment-topic-chips .chip-btn')
          .forEach((b) => b.classList.toggle('is-selected', b === btn));
      });
    });

    const renderComments = () => {
      if (!listEl) return;
      clearNode(listEl);
      if (state.comments.length === 0) {
        const li = el('li', { className: 'idea-item' });
        li.appendChild(
          el(
            'p',
            { className: 'idea-item-text' },
            '아직 기록된 검수 코멘트가 없습니다. 임정혁 · 우정원 공동창업자 메모를 남겨주세요.'
          )
        );
        listEl.appendChild(li);
        return;
      }
      state.comments.slice(0, 30).forEach((c) => {
        const li = el('li', { className: 'idea-item' });
        const meta = el('div', { className: 'idea-item-meta mono' });
        meta.append(
          el('strong', {}, c.author),
          document.createTextNode(' · '),
          el('span', {}, c.topic),
          document.createTextNode(' · '),
          el('span', {}, c.time)
        );
        li.append(meta, el('p', { className: 'idea-item-text' }, c.text));
        listEl.appendChild(li);
      });
    };

    const setFeedback = (tone, msg) => {
      if (!feedback) return;
      feedback.classList.remove('is-ok', 'is-warn', 'is-err');
      if (tone) feedback.classList.add(`is-${tone}`);
      feedback.textContent = msg;
    };

    const addCommentLocal = (text) => {
      const entry = {
        id: `cm-${Date.now()}`,
        author: FOUNDERS[state.activeFounder].full,
        topic: selectedTopic,
        text,
        time: new Date().toLocaleString('ko-KR', { hour12: false })
      };
      state.comments.unshift(entry);
      state.comments = state.comments.slice(0, 60);
      saveState();
      renderComments();
      return entry;
    };

    if (textarea && form) {
      textarea.addEventListener('keydown', (ev) => {
        if ((ev.ctrlKey || ev.metaKey) && ev.key === 'Enter') {
          ev.preventDefault();
          form.requestSubmit();
        }
      });
    }

    if (form) {
      form.addEventListener('submit', (ev) => {
        ev.preventDefault();
        const text = (textarea && textarea.value.trim()) || '';
        if (!text) {
          setFeedback('err', '코멘트 내용을 입력해주세요.');
          return;
        }
        addCommentLocal(text);
        if (textarea) textarea.value = '';
        setFeedback('ok', '로컬 검수 기록함에 저장했습니다.');
      });
    }

    if (copyBtn) {
      copyBtn.addEventListener('click', async () => {
        const md = formatPicksMarkdown();
        const ok = await copyText(md);
        setFeedback(ok ? 'ok' : 'warn', ok ? '선정 결과 + 코멘트를 클립보드에 복사했습니다.' : '복사에 실패했습니다.');
      });
    }

    if (bridgeBtn) {
      bridgeBtn.addEventListener('click', async () => {
        const text = (textarea && textarea.value.trim()) || '';
        const bodyText = text || formatPicksMarkdown();
        const sender = FOUNDERS[state.activeFounder].full;
        setFeedback('', '브릿지 전송 중…');
        const isLocal =
          window.location.hostname === '127.0.0.1' || window.location.hostname === 'localhost';
        try {
          if (isLocal) {
            const res = await fetch('/api/dispatch', {
              method: 'POST',
              headers: { 'Content-Type': 'application/json' },
              body: JSON.stringify({
                prompt: `[시사·선정실 · ${selectedTopic}] ${bodyText}`,
                sender,
                dispatch_mode: 'inbox'
              })
            });
            if (!res.ok) throw new Error(`HTTP ${res.status}`);
            if (text) {
              addCommentLocal(text);
              if (textarea) textarea.value = '';
            }
            setFeedback('ok', '로컬 브릿지(/api/dispatch)로 전송 완료!');
            return;
          }
          const res = await fetch(`${IDEA_API_DEFAULT}/api/ideas`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ author: sender, category: selectedTopic, text: bodyText })
          });
          if (!res.ok) throw new Error(`HTTP ${res.status}`);
          if (text) {
            addCommentLocal(text);
            if (textarea) textarea.value = '';
          }
          setFeedback('ok', '공유 릴레이 서버로 전송 완료!');
        } catch (_err) {
          if (text) {
            addCommentLocal(text);
            if (textarea) textarea.value = '';
          }
          setFeedback('warn', '브릿지 미연결 — 브라우저 로컬에 안전 저장했습니다 (복사 버튼으로 전달 가능).');
        }
      });
    }

    renderComments();
  }

  /* ==========================================================================
     Board 5: Remotion v2 9:16 Reels Screening
     ========================================================================== */

  function setupBoard5Reels(reelsData) {
    const video = document.getElementById('review-reel-video');
    const playBtn = document.getElementById('review-reel-play-btn');
    const playLabel = document.getElementById('review-reel-play-label');
    const copyBtn = document.getElementById('review-reel-copy-btn');
    const copyFb = document.getElementById('review-reel-copy-feedback');
    const captionEl = document.getElementById('review-reel-caption');
    const titleEl = document.getElementById('review-reel-title');
    const specEl = document.getElementById('review-reel-spec');
    const summaryEl = document.getElementById('review-reel-summary');

    const item =
      reelsData && Array.isArray(reelsData.items) && reelsData.items[0] ? reelsData.items[0] : null;
    if (item) {
      if (titleEl && item.title) titleEl.textContent = `파일럿 #01 · ${item.title}`;
      if (specEl && item.spec) specEl.textContent = item.spec;
      if (summaryEl && item.subtitle) summaryEl.textContent = item.subtitle;
      if (captionEl && item.copyable_caption) {
        const fullCap = [item.copyable_caption, item.hashtags_line || ''].filter(Boolean).join('\n\n');
        captionEl.textContent = fullCap;
      }
    }

    if (video && playBtn) {
      const syncLabel = () => {
        if (playLabel) playLabel.textContent = video.paused ? '▶ 음성 켜고 미리보기' : '■ 일시정지';
      };
      video.addEventListener('play', syncLabel);
      video.addEventListener('pause', syncLabel);
      video.addEventListener('ended', syncLabel);
      playBtn.addEventListener('click', () => {
        if (video.paused) {
          video.muted = false;
          video.play().catch(() => {});
        } else {
          video.pause();
        }
      });
    }

    if (copyBtn && captionEl) {
      copyBtn.addEventListener('click', async () => {
        const ok = await copyText((captionEl.textContent || '').trim());
        if (copyFb) copyFb.textContent = ok ? '복사 완료!' : '복사 실패';
        window.setTimeout(() => {
          if (copyFb) copyFb.textContent = '';
        }, 2200);
      });
    }
  }

  /* ==========================================================================
     Bootstrap
     ========================================================================== */

  async function init() {
    // Register static Board 4/5 item titles
    allItemTitles.set('v4_full_combat_10s', 'HeroCraft v4 10초 실전투 풀 콤보 녹화');
    allItemTitles.set('hud_v4_neutral', '신규 개편 HUD · 평시 대칭 3D 초상화 (1080p)');
    allItemTitles.set('hud_v4_combo_5hit', '신규 개편 HUD · 5 HIT 콤보 & 피격 플래시 (1080p)');
    allItemTitles.set('pilot_01_combat_xray', 'Remotion v2 9:16 릴스 파일럿 #01');

    // Sticky founder switcher
    document.querySelectorAll('.founder-btn[data-founder]').forEach((btn) => {
      btn.addEventListener('click', () => {
        const fId = btn.getAttribute('data-founder');
        if (fId === 'junghyuk' || fId === 'jungwon') {
          state.activeFounder = fId;
          saveState();
          syncFounderSwitchers();
          showToast(`현재 선정자: ${FOUNDERS[fId].full}`);
        }
      });
    });

    // Copy & Export buttons
    const copyPicksBtn = document.getElementById('btn-copy-picks');
    if (copyPicksBtn) {
      copyPicksBtn.addEventListener('click', async () => {
        const ok = await copyText(formatPicksMarkdown());
        showToast(ok ? '공동창업자 선정 결과를 클립보드에 복사했습니다!' : '복사에 실패했습니다.');
      });
    }

    const exportBtn = document.getElementById('btn-export-picks');
    if (exportBtn) {
      exportBtn.addEventListener('click', () => {
        const blob = new Blob([JSON.stringify(buildExportPayload(), null, 2)], {
          type: 'application/json;charset=utf-8'
        });
        const url = URL.createObjectURL(blob);
        const a = document.createElement('a');
        const dateTag = new Date().toISOString().slice(0, 10);
        a.href = url;
        a.download = `bioforge_review_picks_${dateTag}.json`;
        document.body.appendChild(a);
        a.click();
        document.body.removeChild(a);
        URL.revokeObjectURL(url);
        showToast(`bioforge_review_picks_${dateTag}.json 내보내기 완료!`);
      });
    }

    // Stop-all single audio button
    const stopAllBtn = document.getElementById('btn-audio-stop-all');
    if (stopAllBtn) {
      stopAllBtn.addEventListener('click', () => {
        stopSingleTrack();
        const nowText = document.getElementById('audio-now-text');
        if (nowText) nowText.textContent = '재생을 정지했습니다.';
      });
    }

    // Fetch JSON decks in parallel
    const [sfxRes, deckRes, reelsRes] = await Promise.allSettled([
      fetch(SFX_URL, { cache: 'no-store' }).then((r) => (r.ok ? r.json() : null)),
      fetch(DECK_URL, { cache: 'no-store' }).then((r) => (r.ok ? r.json() : null)),
      fetch(REELS_URL, { cache: 'no-store' }).then((r) => (r.ok ? r.json() : null))
    ]);

    const sfxData = sfxRes.status === 'fulfilled' ? sfxRes.value : null;
    reviewDeck = deckRes.status === 'fulfilled' ? deckRes.value : null;
    const reelsData = reelsRes.status === 'fulfilled' ? reelsRes.value : null;

    if (sfxData && Array.isArray(sfxData.items)) {
      sfxItems = sfxData.items;
      sfxPresets = Array.isArray(sfxData.mixer_presets) ? sfxData.mixer_presets : [];
      sfxItems.forEach((it) => {
        sfxById.set(it.id, it);
        allItemTitles.set(it.id, it.label);
      });
      populateMixerSelects();
      updateAudioCategoryTabCounts();
      renderAudioWall();
    }

    if (reviewDeck) {
      (reviewDeck.motions || []).forEach((m) => allItemTitles.set(m.id, m.title));
      (reviewDeck.vfx || []).forEach((v) => allItemTitles.set(v.id, v.title));
      renderMotionBoard();
      renderVfxBoard();
    }

    // Audio filter tabs
    document.querySelectorAll('#audio-filter-tabs .filter-tab').forEach((tab) => {
      tab.addEventListener('click', () => {
        activeAudioCat = tab.getAttribute('data-audio-cat') || 'all';
        document.querySelectorAll('#audio-filter-tabs .filter-tab').forEach((t) => {
          const active = t === tab;
          t.classList.toggle('is-active', active);
          t.setAttribute('aria-selected', active ? 'true' : 'false');
        });
        renderAudioWall();
      });
    });

    // Motion filter tabs
    document.querySelectorAll('#motion-filter-tabs .filter-tab').forEach((tab) => {
      tab.addEventListener('click', () => {
        activeMotionCat = tab.getAttribute('data-motion-cat') || 'all';
        document.querySelectorAll('#motion-filter-tabs .filter-tab').forEach((t) => {
          const active = t === tab;
          t.classList.toggle('is-active', active);
          t.setAttribute('aria-selected', active ? 'true' : 'false');
        });
        renderMotionBoard();
      });
    });

    // 3-Layer Mixer Presets & Custom Play
    document.querySelectorAll('.mixer-preset-btn[data-preset]').forEach((btn) => {
      btn.addEventListener('click', () => {
        const pid = btn.getAttribute('data-preset');
        const preset = sfxPresets.find((p) => p.id === pid);
        if (!preset) return;
        const selW = document.getElementById('select-whoosh');
        const selS = document.getElementById('select-snap');
        const selT = document.getElementById('select-thud');
        if (selW) selW.value = preset.whoosh;
        if (selS) selS.value = preset.snap;
        if (selT) selT.value = preset.thud;
        playThreeLayerMix(preset.whoosh, preset.snap, preset.thud, preset.label);
      });
    });

    const customMixBtn = document.getElementById('btn-play-custom-mix');
    if (customMixBtn) {
      customMixBtn.addEventListener('click', () => {
        const wId = (document.getElementById('select-whoosh') || {}).value;
        const sId = (document.getElementById('select-snap') || {}).value;
        const tId = (document.getElementById('select-thud') || {}).value;
        playThreeLayerMix(wId, sId, tId, '커스텀 3겹 믹스');
      });
    }

    setupSectionVideoToggle('btn-motion-play-toggle', 'motion-cards-grid');
    setupSectionVideoToggle('btn-vfx-play-toggle', 'vfx-cards-grid');
    setupBoard4AndLightbox();
    setupBoard5Reels(reelsData);
    syncFounderSwitchers();
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }
})();
