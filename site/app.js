(() => {
  'use strict';

  const stageImage = document.getElementById('showcase-image');
  const stageCaptionTitle = document.getElementById('showcase-caption-title');
  const stageCaptionDetail = document.getElementById('showcase-caption-detail');
  const stageCounter = document.getElementById('showcase-counter');
  const zoomBtn = document.getElementById('showcase-zoom-btn');
  const expandBtn = document.getElementById('stage-expand-btn');
  const thumbButtons = Array.from(document.querySelectorAll('.thumb-btn'));

  const lightbox = document.getElementById('shot-lightbox');
  const lightboxImage = document.getElementById('lightbox-image');
  const lightboxTitle = document.getElementById('lightbox-title');
  const lightboxDetail = document.getElementById('lightbox-detail');
  const lightboxCounter = document.getElementById('lightbox-counter');
  const lightboxPrev = document.getElementById('lightbox-prev');
  const lightboxNext = document.getElementById('lightbox-next');
  const lightboxClose = document.getElementById('lightbox-close');

  const releaseVersionEl = document.getElementById('release-version');
  const releaseSizeEl = document.getElementById('release-size');

  const shots = thumbButtons.map((btn, index) => ({
    index,
    button: btn,
    src: btn.dataset.src || '',
    title: btn.dataset.title || '',
    caption: btn.dataset.caption || '',
    alt: btn.dataset.alt || btn.dataset.title || 'HeroCraft v4 실플레이 스크린샷',
  }));

  let activeIndex = 0;
  let lastTrigger = zoomBtn;

  function renderShot(index) {
    if (!shots.length) return;
    const total = shots.length;
    const safeIndex = ((index % total) + total) % total;
    const shot = shots[safeIndex];
    activeIndex = safeIndex;

    if (stageImage && shot.src) {
      stageImage.src = shot.src;
      stageImage.alt = shot.alt;
    }
    if (stageCaptionTitle) stageCaptionTitle.textContent = shot.title;
    if (stageCaptionDetail) stageCaptionDetail.textContent = shot.caption;
    if (stageCounter) stageCounter.textContent = `${safeIndex + 1} / ${total}`;

    shots.forEach((item, idx) => {
      const isCurrent = idx === safeIndex;
      item.button.classList.toggle('is-active', isCurrent);
      item.button.setAttribute('aria-pressed', isCurrent ? 'true' : 'false');
    });

    if (lightbox && lightbox.open) {
      syncLightbox(shot, total);
    }
  }

  function syncLightbox(shot, total) {
    if (!shot) return;
    if (lightboxImage) {
      lightboxImage.src = shot.src;
      lightboxImage.alt = shot.alt;
    }
    if (lightboxTitle) lightboxTitle.textContent = shot.title;
    if (lightboxDetail) lightboxDetail.textContent = shot.caption;
    if (lightboxCounter) lightboxCounter.textContent = `${shot.index + 1} / ${total}`;
  }

  function openLightbox(triggerEl) {
    if (!lightbox || typeof lightbox.showModal !== 'function' || !shots.length) return;
    lastTrigger = triggerEl || zoomBtn;
    syncLightbox(shots[activeIndex], shots.length);
    lightbox.showModal();
  }

  thumbButtons.forEach((btn, idx) => {
    btn.addEventListener('click', () => renderShot(idx));
    btn.addEventListener('keydown', (event) => {
      if (event.key === 'ArrowRight') {
        event.preventDefault();
        const next = (idx + 1) % shots.length;
        renderShot(next);
        shots[next].button.focus();
      } else if (event.key === 'ArrowLeft') {
        event.preventDefault();
        const prev = (idx - 1 + shots.length) % shots.length;
        renderShot(prev);
        shots[prev].button.focus();
      }
    });
  });

  if (zoomBtn) {
    zoomBtn.addEventListener('click', () => openLightbox(zoomBtn));
  }
  if (expandBtn) {
    expandBtn.addEventListener('click', () => openLightbox(expandBtn));
  }

  if (lightbox) {
    if (lightboxPrev) {
      lightboxPrev.addEventListener('click', () => renderShot(activeIndex - 1));
    }
    if (lightboxNext) {
      lightboxNext.addEventListener('click', () => renderShot(activeIndex + 1));
    }
    if (lightboxClose) {
      lightboxClose.addEventListener('click', () => lightbox.close());
    }
    lightbox.addEventListener('click', (event) => {
      if (event.target === lightbox) {
        lightbox.close();
      }
    });
    lightbox.addEventListener('keydown', (event) => {
      if (event.key === 'ArrowLeft') {
        event.preventDefault();
        renderShot(activeIndex - 1);
      } else if (event.key === 'ArrowRight') {
        event.preventDefault();
        renderShot(activeIndex + 1);
      }
    });
    lightbox.addEventListener('close', () => {
      if (lastTrigger && typeof lastTrigger.focus === 'function') lastTrigger.focus();
    });
  }

  function extractShortVersion(rawVersion) {
    if (typeof rawVersion !== 'string' || !rawVersion.trim()) return 'v1.2.1';
    const match = rawVersion.trim().match(/^(v\d+\.\d+\.\d+)/i);
    return match ? match[1] : rawVersion.trim();
  }

  async function hydrateReleaseStatus() {
    if (!releaseVersionEl && !releaseSizeEl) return;
    try {
      const res = await fetch('./data/studio_status.json', { cache: 'no-store' });
      if (!res.ok) return;
      const status = await res.json();
      const shortVersion = extractShortVersion(status && status.version);
      if (releaseVersionEl) releaseVersionEl.textContent = shortVersion;

      if (releaseSizeEl) {
        try {
          const gitRes = await fetch('./data/git_snapshot.json', { cache: 'no-store' });
          if (gitRes.ok) {
            const gitData = await gitRes.json();
            const latestRel =
              Array.isArray(gitData && gitData.releases) &&
              (gitData.releases.find((r) => r && r.is_latest) || gitData.releases[0]);
            if (latestRel && typeof latestRel.asset_size_mb === 'number' && latestRel.asset_size_mb > 0) {
              releaseSizeEl.textContent = `${Math.round(latestRel.asset_size_mb)} MB`;
            }
          }
        } catch (_err) {
          // Keep static fallback ZIP size if git_snapshot is unavailable.
        }
      }
    } catch (_err) {
      // Static fallback release status stays intact.
    }
  }

  renderShot(0);
  hydrateReleaseStatus();
})();
