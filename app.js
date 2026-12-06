(() => {
  'use strict';

  const stageVideo = document.getElementById('showcase-video');
  const stageVideoThumb = document.getElementById('showcase-video-thumb');
  const stageImage = document.getElementById('showcase-image');
  const stageCaptionTitle = document.getElementById('showcase-caption-title');
  const stageCaptionDetail = document.getElementById('showcase-caption-detail');
  const stageCounter = document.getElementById('showcase-counter');
  const zoomBtn = document.getElementById('showcase-zoom-btn');
  const expandBtn = document.getElementById('stage-expand-btn');
  const videoToggleBtn = document.getElementById('stage-video-toggle');
  const videoToggleLabel = document.getElementById('stage-video-toggle-label');
  const thumbButtons = Array.from(document.querySelectorAll('.thumb-btn'));

  const lightbox = document.getElementById('shot-lightbox');
  const lightboxVideo = document.getElementById('lightbox-video');
  const lightboxImage = document.getElementById('lightbox-image');
  const lightboxTitle = document.getElementById('lightbox-title');
  const lightboxDetail = document.getElementById('lightbox-detail');
  const lightboxCounter = document.getElementById('lightbox-counter');
  const lightboxPrev = document.getElementById('lightbox-prev');
  const lightboxNext = document.getElementById('lightbox-next');
  const lightboxClose = document.getElementById('lightbox-close');

  const releaseVersionEl = document.getElementById('release-version');
  const releaseSizeEl = document.getElementById('release-size');

  const FALLBACK_POSTER = './assets/v4_shot_01_cel_duel.jpg';
  const reducedMotionQuery = window.matchMedia('(prefers-reduced-motion: reduce)');

  const shots = thumbButtons.map((btn, index) => ({
    index,
    button: btn,
    type: btn.dataset.type === 'video' ? 'video' : 'image',
    src: btn.dataset.src || '',
    poster: btn.dataset.poster || FALLBACK_POSTER,
    title: btn.dataset.title || '',
    caption: btn.dataset.caption || '',
    alt: btn.dataset.alt || btn.dataset.title || 'HeroCraft v4 실플레이 미디어',
  }));

  let activeIndex = 0;
  let lastTrigger = expandBtn || zoomBtn;
  let userPausedVideo = false;

  const SVG_NS = 'http://www.w3.org/2000/svg';

  function buildToggleIcon(isPaused) {
    const svg = document.createElementNS(SVG_NS, 'svg');
    svg.setAttribute('class', 'stage-btn-icon');
    svg.setAttribute('width', '10');
    svg.setAttribute('height', '10');
    svg.setAttribute('viewBox', '0 0 12 12');
    svg.setAttribute('fill', 'currentColor');
    svg.setAttribute('aria-hidden', 'true');

    if (isPaused) {
      const path = document.createElementNS(SVG_NS, 'path');
      path.setAttribute('d', 'M2.5 1.5L10.5 6L2.5 10.5Z');
      svg.appendChild(path);
    } else {
      const r1 = document.createElementNS(SVG_NS, 'rect');
      r1.setAttribute('x', '2');
      r1.setAttribute('y', '1.5');
      r1.setAttribute('width', '3');
      r1.setAttribute('height', '9');
      const r2 = document.createElementNS(SVG_NS, 'rect');
      r2.setAttribute('x', '7');
      r2.setAttribute('y', '1.5');
      r2.setAttribute('width', '3');
      r2.setAttribute('height', '9');
      svg.append(r1, r2);
    }
    return svg;
  }

  function updateVideoToggleUi(isPaused) {
    if (!videoToggleBtn) return;
    videoToggleBtn.classList.toggle('is-paused', isPaused);
    videoToggleBtn.setAttribute('aria-pressed', isPaused ? 'true' : 'false');
    videoToggleBtn.setAttribute('aria-label', isPaused ? '실플레이 영상 재생' : '실플레이 영상 일시정지');

    const oldIcon = videoToggleBtn.querySelector('.stage-btn-icon');
    const newIcon = buildToggleIcon(isPaused);
    if (oldIcon) {
      oldIcon.replaceWith(newIcon);
    } else {
      videoToggleBtn.prepend(newIcon);
    }

    if (videoToggleLabel) {
      videoToggleLabel.textContent = isPaused ? '재생' : '일시정지';
    }
  }

  function syncStageVideoPlayback() {
    if (!stageVideo) return;
    const current = shots[activeIndex];
    const isVideoSlide = current && current.type === 'video';
    const shouldPause = !isVideoSlide || userPausedVideo || reducedMotionQuery.matches;

    if (shouldPause) {
      stageVideo.pause();
      if (isVideoSlide) updateVideoToggleUi(true);
    } else {
      const playPromise = stageVideo.play();
      if (playPromise && typeof playPromise.then === 'function') {
        playPromise
          .then(() => updateVideoToggleUi(false))
          .catch(() => updateVideoToggleUi(true));
      } else {
        updateVideoToggleUi(stageVideo.paused);
      }
    }
  }

  function toggleStageVideo() {
    if (!stageVideo) return;
    const current = shots[activeIndex];
    if (!current || current.type !== 'video') return;

    if (stageVideo.paused) {
      userPausedVideo = false;
      const playPromise = stageVideo.play();
      if (playPromise && typeof playPromise.then === 'function') {
        playPromise
          .then(() => updateVideoToggleUi(false))
          .catch(() => updateVideoToggleUi(true));
      } else {
        updateVideoToggleUi(false);
      }
    } else {
      userPausedVideo = true;
      stageVideo.pause();
      updateVideoToggleUi(true);
    }
  }

  function renderShot(index) {
    if (!shots.length) return;
    const total = shots.length;
    const safeIndex = ((index % total) + total) % total;
    const shot = shots[safeIndex];
    activeIndex = safeIndex;

    const isVideo = shot.type === 'video';

    if (stageVideo) {
      stageVideo.hidden = !isVideo;
    }
    if (zoomBtn) {
      zoomBtn.hidden = isVideo;
    }
    if (videoToggleBtn) {
      videoToggleBtn.hidden = !isVideo;
    }

    if (!isVideo && stageImage && shot.src) {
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

    syncStageVideoPlayback();

    if (lightbox && lightbox.open) {
      syncLightbox(shot, total);
    }
  }

  function syncLightbox(shot, total) {
    if (!shot) return;
    const isVideo = shot.type === 'video';

    if (lightboxVideo) {
      lightboxVideo.hidden = !isVideo;
      if (isVideo) {
        if (!reducedMotionQuery.matches) {
          lightboxVideo.play().catch(() => {});
        } else {
          lightboxVideo.pause();
        }
      } else {
        lightboxVideo.pause();
      }
    }

    if (lightboxImage) {
      lightboxImage.hidden = isVideo;
      if (!isVideo && shot.src) {
        lightboxImage.src = shot.src;
        lightboxImage.alt = shot.alt;
      }
    }

    if (lightboxTitle) lightboxTitle.textContent = shot.title;
    if (lightboxDetail) lightboxDetail.textContent = shot.caption;
    if (lightboxCounter) lightboxCounter.textContent = `${shot.index + 1} / ${total}`;
  }

  function openLightbox(triggerEl) {
    if (!lightbox || typeof lightbox.showModal !== 'function' || !shots.length) return;
    lastTrigger = triggerEl || expandBtn || zoomBtn;
    syncLightbox(shots[activeIndex], shots.length);
    lightbox.showModal();
  }

  if (stageVideoThumb) {
    stageVideoThumb.addEventListener('error', () => {
      if (stageVideoThumb.getAttribute('src') !== FALLBACK_POSTER) {
        stageVideoThumb.setAttribute('src', FALLBACK_POSTER);
        if (stageVideo) stageVideo.setAttribute('poster', FALLBACK_POSTER);
        if (lightboxVideo) lightboxVideo.setAttribute('poster', FALLBACK_POSTER);
      }
    });
  }

  if (stageVideo) {
    if (reducedMotionQuery.matches) {
      stageVideo.removeAttribute('autoplay');
      stageVideo.pause();
    }
    stageVideo.addEventListener('click', toggleStageVideo);
    stageVideo.addEventListener('play', () => updateVideoToggleUi(false));
    stageVideo.addEventListener('pause', () => updateVideoToggleUi(true));
  }

  if (videoToggleBtn) {
    videoToggleBtn.addEventListener('click', toggleStageVideo);
  }

  const handleReducedMotionChange = (event) => {
    if (event.matches && stageVideo) {
      stageVideo.pause();
      updateVideoToggleUi(true);
    } else {
      syncStageVideoPlayback();
    }
  };
  if (typeof reducedMotionQuery.addEventListener === 'function') {
    reducedMotionQuery.addEventListener('change', handleReducedMotionChange);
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
      if (lightboxVideo) lightboxVideo.pause();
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
