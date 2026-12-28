// Activate both the platform card and badge only after a store URL is live.
var DARTCAD_STORE_URLS = {
  appStore: '',        // iOS / iPadOS App Store
  macAppStore: '',     // Mac App Store
  googlePlay: 'https://play.google.com/store/apps/details?id=dev.milanko.dartcad',
  microsoftStore: '',  // Microsoft Store
  snapStore: ''        // Snap Store (Linux)
};

(function () {
  'use strict';

  var header = document.getElementById('header');
  if (header) {
    var onScroll = function () { header.classList.toggle('scrolled', window.scrollY > 8); };
    onScroll();
    window.addEventListener('scroll', onScroll, { passive: true });
  }

  var menuBtn = document.getElementById('menuBtn');
  var menu = document.getElementById('mobileMenu');
  if (menuBtn && menu) {
    menuBtn.addEventListener('click', function () {
      var open = menu.classList.toggle('open');
      menuBtn.setAttribute('aria-expanded', open ? 'true' : 'false');
    });
    menu.querySelectorAll('a').forEach(function (a) {
      a.addEventListener('click', function () {
        menu.classList.remove('open');
        menuBtn.setAttribute('aria-expanded', 'false');
      });
    });
  }

  document.querySelectorAll('[data-store]').forEach(function (a) {
    var url = DARTCAD_STORE_URLS[a.getAttribute('data-store')];
    if (url) {
      a.href = url;
      a.hidden = false;
      a.removeAttribute('aria-disabled');
      var label = a.querySelector('.pill');
      if (label) {
        label.classList.replace('soon', 'go');
        label.setAttribute('data-i18n', 'hero_ctaDownload');
        label.textContent = 'Download';
      }
      a.removeAttribute('data-soon');
      a.removeAttribute('data-i18n-attr');
    }
  });

  var reveals = document.querySelectorAll('.reveal');
  if ('IntersectionObserver' in window) {
    var io = new IntersectionObserver(function (entries) {
      entries.forEach(function (e) {
        if (e.isIntersecting) { e.target.classList.add('in'); io.unobserve(e.target); }
      });
    }, { threshold: 0.1, rootMargin: '0px 0px -40px 0px' });
    reveals.forEach(function (el) { io.observe(el); });
  } else {
    reveals.forEach(function (el) { el.classList.add('in'); });
  }
})();

// Preserve manual pauses, including when the page goes into the background.
(function () {
  var movie = document.querySelector('video[data-promo]');
  if (!movie || !('IntersectionObserver' in window)) return;
  var reduced = matchMedia('(prefers-reduced-motion: reduce)');
  var visible = false, userPaused = false, autoPaused = false;
  function sync() {
    if (!visible || document.hidden || reduced.matches) {
      if (!movie.paused) {
        autoPaused = true;
        movie.pause();
      }
    } else if (!userPaused && movie.paused) {
      movie.play().catch(function () { /* Native controls remain available. */ });
    }
  }
  movie.addEventListener('pause', function () {
    userPaused = !autoPaused;
    autoPaused = false;
  });
  movie.addEventListener('play', function () { userPaused = false; });
  document.addEventListener('visibilitychange', sync);
  reduced.addEventListener('change', sync);
  new IntersectionObserver(function (entries) {
    visible = entries[0].intersectionRatio >= .35;
    sync();
  }, {threshold: [0, .35]}).observe(movie);
})();
