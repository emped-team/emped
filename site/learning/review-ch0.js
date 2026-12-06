(() => {
  'use strict';

  /* 1. Interactive Chart Data (100% verified from primary literature & BioForge token_ledger) */
  const MAST_VIEWS = {
    frameworks: {
      footnote:
        '출처: Cemri, Stoica, Zaharia et al., MAST (UC Berkeley, arXiv:2503.13657, 2025) — 7개 대표 멀티에이전트 프레임워크 1,642개 트레이스 전수 분석 실측 실패율.',
      rows: [
        { label: 'OpenManus', sub: '자율 범용 멀티에이전트', pct: 86.7, display: '86.7%', tone: 'is-danger' },
        { label: 'Magentic-One', sub: 'Microsoft 오케스트레이터', pct: 78.6, display: '78.6%', tone: 'is-danger' },
        { label: 'MetaGPT', sub: 'SOP 회사 역할 분업', pct: 56.4, display: '56.4%', tone: 'is-amber' },
        { label: 'ChatDev', sub: 'CEO-CTO-개발자 역할놀이', pct: 41.4, display: '41.4%', tone: 'is-amber' },
      ],
    },
    taxonomy: {
      footnote:
        'MAST 14대 실패 모드는 모델 지능 부족이 아니라 3대 구조 결함(역할·명세 설계, 에이전트 간 불일치, 검증·종료 누락)에서 기인한다.',
      rows: [
        { label: 'FC1 · 명세·시스템 설계 오류', sub: '역할 경계 모호 · 종료 조건 미정의 · 반복 루프', pct: 42.0, display: '6개 모드', tone: 'is-danger' },
        { label: 'FC2 · 에이전트 간 불일치', sub: '대화 리셋 · 탈선 · 정보 누락 · 추론-행동 괴리', pct: 37.0, display: '6개 모드', tone: 'is-amber' },
        { label: 'FC3 · 검증·조기 종료 결함', sub: '검증 없는 조기 완료 선언 · 약한 자가 검증', pct: 21.0, display: '2개 핵심', tone: 'is-ink' },
      ],
    },
  };

  const SCALING_VIEWS = {
    topology: {
      footnote:
        '출처: Kim, Liu et al. (Google Research / DeepMind / MIT, arXiv:2512.08296, 2025) & Anthropic Multi-Agent Research System (2025). 작업의 분해 가능성에 따라 멀티에이전트 효과가 정반대로 갈린다.',
      rows: [
        { label: '병렬 리서치 (Anthropic)', sub: '리드 + 격리 병렬 워커 (단, 토큰 15×)', pct: 90.2, display: '+90.2%', tone: 'is-good' },
        { label: '병렬 분해 (Google/MIT)', sub: '중앙 통제 병렬 추론 벤치마크', pct: 80.8, display: '+80.8%', tone: 'is-good' },
        { label: '순차 계획 최선 케이스', sub: '순차 의존 작업에 멀티에이전트 투입', pct: 39.0, display: '-39.0%', tone: 'is-danger' },
        { label: '순차 계획 최악 케이스', sub: '컨텍스트 단절·핸드오프 손실 누적', pct: 70.0, display: '-70.0%', tone: 'is-danger' },
      ],
    },
    error_cost: {
      footnote:
        '중앙 검증 병목은 독립 병렬의 오류 증폭을 17.2× → 4.4×로 억제한다(Google/MIT 2025). 비용 배수는 Anthropic (2025) 및 Agentless (2024) 기준.',
      rows: [
        { label: '독립 병렬 오류 증폭', sub: '교차 검증 없는 무통제 병렬 에이전트', pct: 100.0, display: '17.2×', tone: 'is-danger' },
        { label: '중앙 검증 병목 오류 증폭', sub: '중앙 오케스트레이터 + 외부 검증기 경유', pct: 25.6, display: '4.4×', tone: 'is-good' },
        { label: '멀티에이전트 토큰 배수', sub: '일반 채팅 1× 대비 실측 비용', pct: 87.2, display: '~15×', tone: 'is-amber' },
        { label: '단일 에이전트 + 하네스', sub: '일반 채팅 1× 대비 실측 비용', pct: 23.3, display: '~4×', tone: 'is-ink' },
      ],
    },
  };

  const LEDGER_VIEWS = {
    dec04: {
      footnote:
        '실측 원본: BioForge token_ledger/2026-12-04.md (Antigravity transcript_full.jsonl 전수 집계 · 일일 총 58.0M 토큰). 총괄디렉터 1명이 3분 폴링·무유휴 스폰으로 12.52M(21.6%, 876회 호출)을 소모했다.',
      rows: [
        { label: '총괄디렉터 (3분 폴링·1만 스텝)', sub: '876회 호출 · 관리/폴링 병목', pct: 100.0, display: '12.52M', tone: 'is-danger' },
        { label: '전투·모션·PVE (#1/#2/#7)', sub: '1,022회 호출 · Carbon High 집중', pct: 91.9, display: '11.50M', tone: 'is-ink' },
        { label: '아트·모델링 (#4/#16)', sub: '657회 호출 · 모듈러 v3 제작', pct: 63.5, display: '7.95M', tone: 'is-ink' },
        { label: 'UI·UX (#10)', sub: '124회 호출', pct: 43.5, display: '5.44M', tone: 'is-ink' },
        { label: '마케팅·교육 (하루 3회 EDU)', sub: '130회 호출 · 매일 전체 재편집', pct: 31.1, display: '3.89M', tone: 'is-amber' },
        { label: '독립 감사관 (ART/CARBON)', sub: '245회 호출 · 5/5 APPROVE 핵심 게이트', pct: 26.9, display: '3.37M', tone: 'is-good' },
        { label: '기타·AX·비서·네트·QA', sub: '개인 대화·AX·브릿지 등 합산', pct: 90.9, display: '13.32M', tone: 'is-ink' },
      ],
    },
    before_after: {
      footnote:
        '비교 실측: 2026-12-04 (58.0M/일, 폴링·무유휴·3×EDU) vs 2026-12-06 09:53 KST Token-Diet v2 실측 (총 3.18M · 총괄 v2 2.09M + 비서 1.09M, 일일 15M 상한 대비 21.2%).',
      rows: [
        { label: '12-04 일일 총합 (개편 전)', sub: '17부서·3분 폴링·무유휴·3×EDU', pct: 100.0, display: '58.00M', tone: 'is-danger' },
        { label: 'Token-Diet v2 일일 안전 상한', sub: '초과 시 비핵심 작업 자동 일시정지', pct: 25.9, display: '15.00M', tone: 'is-amber' },
        { label: '12-04 총괄 1인 폴링 소모', sub: '0. 총괄디렉터 단일 세션 10,126스텝', pct: 21.6, display: '12.52M', tone: 'is-danger' },
        { label: '12-06 실측 총합 (09:53 기준)', sub: '조준75°·QA정합·IP정리·크론개편 완료', pct: 5.5, display: '3.18M', tone: 'is-good' },
      ],
    },
  };

  function renderBars(containerId, footnoteId, view) {
    const host = document.getElementById(containerId);
    const foot = document.getElementById(footnoteId);
    if (!host || !view) return;
    host.innerHTML = view.rows
      .map(
        (r) => `
        <div class="bar-row">
          <div class="bar-label">${r.label}<small>${r.sub}</small></div>
          <div class="bar-track" role="img" aria-label="${r.label}: ${r.display}">
            <div class="bar-fill ${r.tone || ''}" style="width: ${Math.max(3, Math.min(100, r.pct))}%"></div>
          </div>
          <div class="bar-val mono ${r.tone === 'is-danger' ? 'is-danger' : r.tone === 'is-good' ? 'is-good' : ''}">${r.display}</div>
        </div>`
      )
      .join('');
    if (foot) foot.textContent = view.footnote;
  }

  function bindChartGroup(tabSelector, views, stageId, footId, defaultKey) {
    const tabs = Array.from(document.querySelectorAll(tabSelector));
    const activate = (key) => {
      const v = views[key] || views[defaultKey];
      renderBars(stageId, footId, v);
      tabs.forEach((btn) => {
        const on = btn.dataset.view === key;
        btn.classList.toggle('is-active', on);
        btn.setAttribute('aria-pressed', on ? 'true' : 'false');
      });
    };
    tabs.forEach((btn) => {
      btn.addEventListener('click', () => activate(btn.dataset.view));
    });
    activate(defaultKey);
  }

  /* 2. BioForge Fitness Scorecard Filter */
  function setupScorecardFilter() {
    const pills = Array.from(document.querySelectorAll('[data-score-filter]'));
    const rows = Array.from(document.querySelectorAll('#fitness-score-body tr'));
    const counter = document.getElementById('fitness-filter-count');
    if (!pills.length || !rows.length) return;

    const apply = (kind) => {
      let shown = 0;
      rows.forEach((tr) => {
        const match = kind === 'all' || tr.dataset.grade === kind;
        tr.hidden = !match;
        if (match) shown += 1;
      });
      if (counter) counter.textContent = `${shown} / ${rows.length} 항목 표시`;
      pills.forEach((p) => {
        const active = p.dataset.scoreFilter === kind;
        p.classList.toggle('is-active', active);
        p.setAttribute('aria-pressed', active ? 'true' : 'false');
      });
    };

    pills.forEach((p) => p.addEventListener('click', () => apply(p.dataset.scoreFilter)));
    apply('all');
  }

  /* 3. Reading Progress Bar & TOC Scroll Spy */
  function setupReadingSpy() {
    const bar = document.getElementById('read-progress-bar');
    const links = Array.from(document.querySelectorAll('.toc-link'));
    const sections = links
      .map((a) => ({ a, el: document.querySelector(a.getAttribute('href')) }))
      .filter((x) => x.el);

    const onScroll = () => {
      const top = window.scrollY || document.documentElement.scrollTop || 0;
      const max = Math.max(1, document.documentElement.scrollHeight - window.innerHeight);
      if (bar) {
        bar.style.width = `${Math.min(100, Math.max(0, (top / max) * 100)).toFixed(1)}%`;
      }
      const probe = top + 120;
      let activeHref = sections.length ? sections[0].a.getAttribute('href') : '';
      for (const s of sections) {
        const absTop = s.el.getBoundingClientRect().top + top;
        if (absTop <= probe) activeHref = s.a.getAttribute('href');
      }
      links.forEach((a) => a.classList.toggle('is-active', a.getAttribute('href') === activeHref));
    };

    window.addEventListener('scroll', onScroll, { passive: true });
    window.addEventListener('resize', onScroll, { passive: true });
    onScroll();
  }

  document.addEventListener('DOMContentLoaded', () => {
    bindChartGroup('[data-chart="mast"]', MAST_VIEWS, 'chart-mast-stage', 'chart-mast-foot', 'frameworks');
    bindChartGroup('[data-chart="scaling"]', SCALING_VIEWS, 'chart-scaling-stage', 'chart-scaling-foot', 'topology');
    bindChartGroup('[data-chart="ledger"]', LEDGER_VIEWS, 'chart-ledger-stage', 'chart-ledger-foot', 'dec04');
    setupScorecardFilter();
    setupReadingSpy();
  });
})();
