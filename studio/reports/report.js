(() => {
  'use strict';

  function initReportDeck() {
    const scroller = document.getElementById('deck-scroller');
    const slides = Array.from(document.querySelectorAll('.slide'));
    const dots = Array.from(document.querySelectorAll('.deck-dot'));
    const prevBtn = document.getElementById('deck-prev');
    const nextBtn = document.getElementById('deck-next');
    const counter = document.getElementById('deck-counter');
    if (!scroller || !slides.length) return;

    let currentIdx = 0;

    const syncSlideVideos = (activeIdx) => {
      slides.forEach((slide, i) => {
        slide.querySelectorAll('video').forEach((v) => {
          v.muted = true;
          if (i === activeIdx) {
            const p = v.play();
            if (p && typeof p.catch === 'function') {
              p.catch(() => {});
            }
          } else {
            try {
              v.pause();
            } catch (_) {}
          }
        });
      });
    };

    const setActive = (idx) => {
      currentIdx = Math.max(0, Math.min(slides.length - 1, idx));
      if (counter) {
        counter.textContent = `${String(currentIdx + 1).padStart(2, '0')} / ${String(slides.length).padStart(2, '0')}`;
      }
      dots.forEach((dot, i) => {
        dot.classList.toggle('is-active', i === currentIdx);
        dot.setAttribute('aria-current', i === currentIdx ? 'true' : 'false');
      });
      if (prevBtn) prevBtn.disabled = currentIdx === 0;
      if (nextBtn) nextBtn.disabled = currentIdx === slides.length - 1;
      syncSlideVideos(currentIdx);
    };

    const goTo = (idx) => {
      const clamped = Math.max(0, Math.min(slides.length - 1, idx));
      slides[clamped].scrollIntoView({ behavior: 'smooth', block: 'start' });
      setActive(clamped);
    };

    if ('IntersectionObserver' in window) {
      const io = new IntersectionObserver(
        (entries) => {
          entries.forEach((entry) => {
            if (entry.isIntersecting && entry.intersectionRatio >= 0.5) {
              const i = slides.indexOf(entry.target);
              if (i >= 0) setActive(i);
            }
          });
        },
        { root: scroller, threshold: [0.55] }
      );
      slides.forEach((s) => io.observe(s));
    }

    dots.forEach((dot, i) => {
      dot.addEventListener('click', () => goTo(i));
    });
    if (prevBtn) prevBtn.addEventListener('click', () => goTo(currentIdx - 1));
    if (nextBtn) nextBtn.addEventListener('click', () => goTo(currentIdx + 1));

    document.addEventListener('keydown', (ev) => {
      if (ev.key === 'ArrowRight' || ev.key === 'ArrowDown' || ev.key === 'PageDown') {
        ev.preventDefault();
        goTo(currentIdx + 1);
      } else if (ev.key === 'ArrowLeft' || ev.key === 'ArrowUp' || ev.key === 'PageUp') {
        ev.preventDefault();
        goTo(currentIdx - 1);
      }
    });

    // Video fallback handler (when media is not bundled in local repo preview)
    document.querySelectorAll('.video-pane video').forEach((vid) => {
      const showFallback = () => {
        const pane = vid.closest('.video-pane');
        if (!pane) return;
        const ph = pane.querySelector('.video-placeholder');
        if (ph) ph.hidden = false;
        vid.style.display = 'none';
      };
      vid.addEventListener('error', showFallback);
      const src = vid.querySelector('source');
      if (src) src.addEventListener('error', showFallback);
    });

    setActive(0);
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', initReportDeck);
  } else {
    initReportDeck();
  }
})();
