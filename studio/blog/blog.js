(() => {
  'use strict';

  const LEGACY_SLUG_MAP = {
    'non-cs-founders-17-ai-departments': 'bioinfo-researcher-17-ai-fighting-game',
    'combat-feel-bound-screw-vv-escape': 'combat-feel-vv-escape-and-taunt-emotes',
  };

  function esc(val) {
    return String(val == null ? '' : val)
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;')
      .replace(/'/g, '&#39;');
  }

  async function loadBlogData() {
    try {
      const res = await fetch('../data/blog.json', { cache: 'no-store' });
      if (!res.ok) throw new Error('HTTP ' + res.status);
      const data = await res.json();
      if (data && Array.isArray(data.posts)) return data;
    } catch (err) {
      console.warn('[BioForge Lab Dispatch] Failed to load ../data/blog.json:', err);
    }
    return { version: 2, updated_at: '', categories: [], posts: [] };
  }

  function showToast(msg) {
    const toast = document.getElementById('copy-toast');
    if (!toast) return;
    toast.textContent = msg;
    toast.hidden = false;
    window.clearTimeout(toast._timer);
    toast._timer = window.setTimeout(() => {
      toast.hidden = true;
    }, 2800);
  }

  async function copyTextSafe(text) {
    if (navigator.clipboard && window.isSecureContext) {
      try {
        await navigator.clipboard.writeText(text);
        return true;
      } catch (_) {
        // Fallback below
      }
    }
    const ta = document.createElement('textarea');
    ta.value = text;
    ta.setAttribute('readonly', '');
    ta.style.position = 'fixed';
    ta.style.left = '-9999px';
    ta.style.top = '0';
    document.body.appendChild(ta);
    ta.select();
    let ok = false;
    try {
      ok = document.execCommand('copy');
    } catch (_) {
      ok = false;
    }
    document.body.removeChild(ta);
    return ok;
  }

  /* ==================== INDEX PAGE ==================== */
  function renderIndex(data) {
    const posts = Array.isArray(data.posts) ? data.posts : [];
    const categories = Array.isArray(data.categories) ? data.categories : [];
    const tabsHost = document.getElementById('category-tabs');
    const searchInput = document.getElementById('blog-search');
    const featuredHost = document.getElementById('featured-host');
    const gridHost = document.getElementById('feed-grid');
    const countLabel = document.getElementById('feed-count-label');
    const updatedLabel = document.getElementById('feed-updated-label');
    const statCount = document.getElementById('stat-post-count');

    if (statCount) statCount.textContent = posts.length + ' 편';
    if (updatedLabel && data.updated_at) {
      updatedLabel.textContent = 'UPDATED ' + data.updated_at;
    }

    const params = new URLSearchParams(window.location.search);
    let activeCat = params.get('cat') || 'all';
    if (!categories.some((c) => c.id === activeCat)) activeCat = 'all';

    function renderTabs() {
      if (!tabsHost) return;
      tabsHost.innerHTML = categories
        .map((cat) => {
          const cnt =
            cat.id === 'all'
              ? posts.length
              : posts.filter((p) => p.category === cat.id).length;
          const active = cat.id === activeCat ? ' is-active' : '';
          return (
            '<button type="button" class="cat-tab' +
            active +
            '" data-cat="' +
            esc(cat.id) +
            '" role="tab" aria-selected="' +
            (cat.id === activeCat ? 'true' : 'false') +
            '">' +
            '<span>' +
            esc(cat.label) +
            '</span>' +
            '<span class="cat-tab-count mono">' +
            cnt +
            '</span>' +
            '</button>'
          );
        })
        .join('');

      tabsHost.querySelectorAll('.cat-tab').forEach((btn) => {
        btn.addEventListener('click', () => {
          activeCat = btn.getAttribute('data-cat') || 'all';
          const nextUrl = new URL(window.location.href);
          if (activeCat === 'all') {
            nextUrl.searchParams.delete('cat');
          } else {
            nextUrl.searchParams.set('cat', activeCat);
          }
          window.history.replaceState(null, '', nextUrl.toString());
          renderTabs();
          drawFeed();
        });
      });
    }

    function renderFeatured(post) {
      if (!featuredHost) return;
      if (!post) {
        featuredHost.innerHTML = '';
        return;
      }
      const postUrl = './post.html?slug=' + encodeURIComponent(post.slug);
      const hlHtml = (post.highlights || [])
        .map(
          (h) =>
            '<div class="metric-item">' +
            '<span class="metric-label mono">' +
            esc(h.label) +
            '</span>' +
            '<span class="metric-value">' +
            esc(h.value) +
            '</span>' +
            '</div>'
        )
        .join('');
      const tagText = (post.tags || []).map((t) => '#' + t).join('  ');

      featuredHost.innerHTML =
        '<a class="featured-entry" href="' +
        postUrl +
        '">' +
        '<div class="featured-media">' +
        '<div class="plate-meta mono">' +
        '<strong>LEAD DISPATCH // ' +
        esc(post.issue) +
        '</strong>' +
        '<span>HEROCRAFT LIVE CAPTURE</span>' +
        '</div>' +
        '<div class="featured-img-wrap">' +
        '<img src="' +
        esc(post.cover) +
        '" alt="' +
        esc(post.cover_alt) +
        '" width="720" height="406" />' +
        '</div>' +
        '</div>' +
        '<div class="featured-body">' +
        '<div>' +
        '<div class="entry-index-line mono">' +
        '<span class="entry-no">' +
        esc(post.issue) +
        '</span>' +
        '<span class="entry-sep">/</span>' +
        '<span>' +
        esc(post.category_label) +
        '</span>' +
        '<span class="entry-sep">/</span>' +
        '<span>' +
        esc(post.date) +
        ' · ' +
        esc(post.read_min) +
        '분</span>' +
        '</div>' +
        '<h2 class="featured-title">' +
        esc(post.title) +
        '</h2>' +
        '<p class="featured-summary">' +
        esc(post.summary) +
        '</p>' +
        '<div class="lab-metrics-strip">' +
        hlHtml +
        '</div>' +
        '</div>' +
        '<div class="entry-foot">' +
        '<span class="tag-line mono">' +
        esc(tagText) +
        '</span>' +
        '<span class="read-link mono">전문 읽기 &amp; 복붙 →</span>' +
        '</div>' +
        '</div>' +
        '</a>';
    }

    function renderCard(post) {
      const postUrl = './post.html?slug=' + encodeURIComponent(post.slug);
      const tagText = (post.tags || [])
        .slice(0, 3)
        .map((t) => '#' + t)
        .join('  ');
      return (
        '<a class="archive-entry" href="' +
        postUrl +
        '">' +
        '<div class="entry-index-line mono">' +
        '<span class="entry-no">' +
        esc(post.issue) +
        '</span>' +
        '<span class="entry-sep">/</span>' +
        '<span>' +
        esc(post.category_label) +
        '</span>' +
        '<span class="entry-sep">/</span>' +
        '<span>' +
        esc(post.read_min) +
        'MIN</span>' +
        '</div>' +
        '<div class="entry-img-wrap">' +
        '<img src="' +
        esc(post.cover) +
        '" alt="' +
        esc(post.cover_alt) +
        '" loading="lazy" width="720" height="406" />' +
        '</div>' +
        '<div>' +
        '<h3 class="entry-title">' +
        esc(post.title) +
        '</h3>' +
        '<p class="entry-summary">' +
        esc(post.summary) +
        '</p>' +
        '</div>' +
        '<div class="entry-foot">' +
        '<span class="tag-line mono">' +
        esc(tagText) +
        '</span>' +
        '<span class="read-link mono">읽기 →</span>' +
        '</div>' +
        '</a>'
      );
    }

    function drawFeed() {
      const q = (searchInput ? searchInput.value : '').trim().toLowerCase();
      const filtered = posts.filter((p) => {
        if (activeCat !== 'all' && p.category !== activeCat) return false;
        if (q) {
          const hay = [
            p.title,
            p.subtitle,
            p.summary,
            p.category_label,
            p.issue,
            (p.tags || []).join(' '),
          ]
            .join(' ')
            .toLowerCase();
          if (!hay.includes(q)) return false;
        }
        return true;
      });

      if (countLabel) {
        countLabel.textContent = 'INDEX ' + filtered.length + ' / ' + posts.length + ' NOTES';
      }

      if (!filtered.length) {
        renderFeatured(null);
        if (gridHost) {
          gridHost.innerHTML =
            '<div class="empty-state"><strong>조건에 맞는 기록이 없습니다.</strong><br/>카테고리나 검색어를 비워 보세요.</div>';
        }
        return;
      }

      const [lead, ...rest] = filtered;
      renderFeatured(lead);
      if (gridHost) {
        gridHost.innerHTML = rest.length ? rest.map(renderCard).join('') : '';
      }
    }

    if (searchInput) {
      searchInput.addEventListener('input', drawFeed);
    }

    renderTabs();
    drawFeed();
  }

  /* ==================== POST READER PAGE ==================== */
  function renderSectionBlock(block) {
    if (!block || !block.type) return '';
    switch (block.type) {
      case 'paragraph':
        return '<p>' + esc(block.text) + '</p>';

      case 'heading':
        return (
          '<div class="section-heading">' +
          (block.index ? '<span class="section-num mono">' + esc(block.index) + '</span>' : '') +
          '<h2>' +
          esc(block.text) +
          '</h2>' +
          '</div>'
        );

      case 'quote':
        return (
          '<blockquote class="pull-quote">' +
          (block.speaker ? '<span class="quote-source mono">' + esc(block.speaker) + '</span>' : '') +
          '<p>“' +
          esc(block.text) +
          '”</p>' +
          '</blockquote>'
        );

      case 'figure':
        return (
          '<figure class="body-plate">' +
          '<div class="plate-meta mono">' +
          '<strong>' +
          esc(block.tag || 'LIVE CAPTURE') +
          '</strong>' +
          '<span>HEROCRAFT 3-BODY</span>' +
          '</div>' +
          '<img src="' +
          esc(block.src) +
          '" alt="' +
          esc(block.alt) +
          '" loading="lazy" width="720" height="406" />' +
          (block.caption
            ? '<figcaption class="plate-caption mono">' + esc(block.caption) + '</figcaption>'
            : '') +
          '</figure>'
        );

      case 'compare_figures':
        return (
          '<div class="compare-plate">' +
          '<div class="compare-head mono">' +
          esc(block.title || 'BEFORE / AFTER COMPARISON') +
          '</div>' +
          '<div class="compare-grid">' +
          '<div class="compare-col">' +
          '<span class="compare-tag mono">' +
          esc(block.before.label || 'BEFORE') +
          '</span>' +
          '<img src="' +
          esc(block.before.src) +
          '" alt="' +
          esc(block.before.alt) +
          '" loading="lazy" width="720" height="406" />' +
          '<p class="compare-cap">' +
          esc(block.before.caption) +
          '</p>' +
          '</div>' +
          '<div class="compare-col">' +
          '<span class="compare-tag is-after mono">' +
          esc(block.after.label || 'AFTER') +
          '</span>' +
          '<img src="' +
          esc(block.after.src) +
          '" alt="' +
          esc(block.after.alt) +
          '" loading="lazy" width="720" height="406" />' +
          '<p class="compare-cap">' +
          esc(block.after.caption) +
          '</p>' +
          '</div>' +
          '</div>' +
          '</div>'
        );

      case 'list': {
        const itemsHtml = (block.items || [])
          .map(
            (it) =>
              '<li><strong>' +
              esc(it.head) +
              '</strong><span>' +
              esc(it.body) +
              '</span></li>'
          )
          .join('');
        return (
          '<div class="note-list-box">' +
          (block.title ? '<h3 class="note-list-title">' + esc(block.title) + '</h3>' : '') +
          '<ul class="note-list">' +
          itemsHtml +
          '</ul>' +
          '</div>'
        );
      }

      case 'metrics_table': {
        const ths = (block.headers || []).map((h) => '<th>' + esc(h) + '</th>').join('');
        const trs = (block.rows || [])
          .map(
            (row) =>
              '<tr>' +
              row.map((cell) => '<td>' + esc(cell) + '</td>').join('') +
              '</tr>'
          )
          .join('');
        return (
          '<div class="booktabs-wrap">' +
          (block.caption
            ? '<div class="booktabs-caption mono">' + esc(block.caption) + '</div>'
            : '') +
          '<div class="table-scroll">' +
          '<table class="booktabs-table">' +
          '<thead><tr>' +
          ths +
          '</tr></thead>' +
          '<tbody>' +
          trs +
          '</tbody>' +
          '</table>' +
          '</div>' +
          '</div>'
        );
      }

      case 'callout':
        return (
          '<aside class="lab-callout">' +
          (block.title ? '<h3>' + esc(block.title) + '</h3>' : '') +
          '<p>' +
          esc(block.text) +
          '</p>' +
          '</aside>'
        );

      default:
        return '';
    }
  }

  function buildCopyBarHtml(slotId) {
    return (
      '<div class="copy-bar">' +
      '<div class="copy-bar-copy">' +
      '<span class="copy-bar-kicker mono">NAVER BLOG · TISTORY EXPORT</span>' +
      '<span class="copy-bar-desc">이미지 삽입 표시([이미지: ...])까지 정리된 원문을 1클릭으로 복사합니다.</span>' +
      '</div>' +
      '<div class="copy-bar-actions">' +
      '<button type="button" class="btn-copy-main" data-copy-trigger="' +
      slotId +
      '">네이버/티스토리 복붙용 텍스트 복사</button>' +
      '<button type="button" class="btn-copy-ghost mono" data-preview-toggle="' +
      slotId +
      '">원문 펼치기</button>' +
      '</div>' +
      '</div>' +
      '<div class="raw-drawer" id="raw-copy-drawer-' +
      slotId +
      '" hidden>' +
      '<textarea class="raw-textarea" id="raw-copy-textarea-' +
      slotId +
      '" readonly aria-label="네이버 및 티스토리 복붙용 텍스트"></textarea>' +
      '</div>'
    );
  }

  function renderPost(data) {
    const root = document.getElementById('article-root');
    if (!root) return;
    const posts = Array.isArray(data.posts) ? data.posts : [];
    if (!posts.length) {
      root.innerHTML =
        '<div class="container"><div class="empty-state">게시된 기록이 아직 없습니다.</div></div>';
      return;
    }

    const params = new URLSearchParams(window.location.search);
    const rawSlug = params.get('slug') || '';
    const resolvedSlug = LEGACY_SLUG_MAP[rawSlug] || rawSlug;
    const post = posts.find((p) => p.slug === resolvedSlug) || posts[0];
    const prevPost = post.prev_slug ? posts.find((p) => p.slug === post.prev_slug) : null;
    const nextPost = post.next_slug ? posts.find((p) => p.slug === post.next_slug) : null;

    document.title = post.title + ' — BioForge Lab Dispatch';
    const headerIssue = document.getElementById('post-header-issue');
    if (headerIssue) {
      headerIssue.textContent = post.issue + ' · ' + post.category_label;
    }

    const hlHtml = (post.highlights || [])
      .map(
        (h) =>
          '<div class="article-metric-cell">' +
          '<span class="article-metric-label mono">' +
          esc(h.label) +
          '</span>' +
          '<span class="article-metric-val">' +
          esc(h.value) +
          '</span>' +
          '</div>'
      )
      .join('');

    const tagText = (post.tags || []).map((t) => '#' + t).join('  ');
    const sectionsHtml = (post.sections || []).map(renderSectionBlock).join('');

    const prevCardHtml = prevPost
      ? '<a class="page-nav-item" href="./post.html?slug=' +
        encodeURIComponent(prevPost.slug) +
        '">' +
        '<span class="page-nav-dir mono">← 이전 기록 · ' +
        esc(prevPost.issue) +
        '</span>' +
        '<span class="page-nav-title">' +
        esc(prevPost.title) +
        '</span>' +
        '</a>'
      : '<div class="page-nav-item is-empty">' +
        '<span class="page-nav-dir mono">← 이전 기록 없음</span>' +
        '<span class="page-nav-title">첫 번째 랩 노트입니다</span>' +
        '</div>';

    const nextCardHtml = nextPost
      ? '<a class="page-nav-item is-next" href="./post.html?slug=' +
        encodeURIComponent(nextPost.slug) +
        '">' +
        '<span class="page-nav-dir mono">다음 기록 읽기 · ' +
        esc(nextPost.issue) +
        ' →</span>' +
        '<span class="page-nav-title">' +
        esc(nextPost.title) +
        '</span>' +
        '</a>'
      : '<a class="page-nav-item is-next" href="./">' +
        '<span class="page-nav-dir mono">ALL NOTES →</span>' +
        '<span class="page-nav-title">전체 기록 목록으로 돌아가기</span>' +
        '</a>';

    root.innerHTML =
      '<article class="container article-shell">' +
      '<header class="article-header">' +
      '<div class="entry-index-line mono">' +
      '<span class="entry-no">' +
      esc(post.issue) +
      '</span>' +
      '<span class="entry-sep">/</span>' +
      '<span>' +
      esc(post.category_label) +
      '</span>' +
      '<span class="entry-sep">/</span>' +
      '<span>' +
      esc(post.date) +
      ' · ' +
      esc(post.read_min) +
      '분 읽기</span>' +
      '</div>' +
      '<h1 class="article-title">' +
      esc(post.title) +
      '</h1>' +
      '<p class="article-subtitle">' +
      esc(post.subtitle) +
      '</p>' +
      '<div class="article-byline mono">' +
      '<span>BY ' +
      esc(post.author) +
      '</span>' +
      '<span>' +
      esc(tagText) +
      '</span>' +
      '</div>' +
      '</header>' +
      buildCopyBarHtml('top') +
      '<figure class="hero-plate">' +
      '<div class="plate-meta mono">' +
      '<strong>COVER PLATE // ' +
      esc(post.issue) +
      '</strong>' +
      '<span>HEROCRAFT ORIGINAL 3-BODY</span>' +
      '</div>' +
      '<img src="' +
      esc(post.cover) +
      '" alt="' +
      esc(post.cover_alt) +
      '" width="720" height="406" />' +
      '<figcaption class="plate-caption mono">' +
      esc(post.cover_caption) +
      '</figcaption>' +
      '</figure>' +
      '<div class="article-metrics" aria-label="핵심 요약 지표">' +
      hlHtml +
      '</div>' +
      '<div class="article-body">' +
      sectionsHtml +
      '</div>' +
      '<div class="article-end-copy">' +
      buildCopyBarHtml('bottom') +
      '</div>' +
      '<nav class="post-pagination" aria-label="이전 기록과 다음 기록">' +
      prevCardHtml +
      nextCardHtml +
      '</nav>' +
      '</article>';

    const rawText = post.naver_copy_text || '';
    ['top', 'bottom'].forEach((slot) => {
      const ta = document.getElementById('raw-copy-textarea-' + slot);
      if (ta) ta.value = rawText;
    });

    root.querySelectorAll('[data-copy-trigger]').forEach((btn) => {
      btn.addEventListener('click', async () => {
        const ok = await copyTextSafe(rawText);
        if (ok) {
          btn.classList.add('is-copied');
          btn.textContent = '✓ 복사 완료 · 네이버/티스토리에 붙여넣기';
          showToast('네이버/티스토리 복붙용 텍스트를 복사했습니다.');
          window.setTimeout(() => {
            btn.classList.remove('is-copied');
            btn.textContent = '네이버/티스토리 복붙용 텍스트 복사';
          }, 2400);
        } else {
          showToast('자동 복사가 차단됐습니다. 아래 원문 펼치기에서 복사해 주세요.');
        }
      });
    });

    root.querySelectorAll('[data-preview-toggle]').forEach((btn) => {
      btn.addEventListener('click', () => {
        const slot = btn.getAttribute('data-preview-toggle');
        const drawer = document.getElementById('raw-copy-drawer-' + slot);
        if (!drawer) return;
        const willOpen = drawer.hidden;
        drawer.hidden = !willOpen;
        btn.textContent = willOpen ? '원문 접기' : '원문 펼치기';
      });
    });

    const bar = document.getElementById('reading-progress-bar');
    if (bar) {
      const updateBar = () => {
        const doc = document.documentElement;
        const max = doc.scrollHeight - doc.clientHeight;
        const pct = max > 0 ? Math.min(100, Math.max(0, (window.scrollY / max) * 100)) : 0;
        bar.style.width = pct.toFixed(1) + '%';
      };
      window.addEventListener('scroll', updateBar, { passive: true });
      updateBar();
    }
  }

  async function init() {
    const page = document.body ? document.body.getAttribute('data-page') : '';
    const data = await loadBlogData();
    if (page === 'blog-index') {
      renderIndex(data);
    } else if (page === 'blog-post') {
      renderPost(data);
    }
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }
})();
