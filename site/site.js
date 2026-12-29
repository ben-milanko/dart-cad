// Activate both the platform card and badge only after a store URL is live.
var DARTCAD_STORE_URLS = {
  appStore: '',        // iOS / iPadOS App Store
  macAppStore: '',     // Mac App Store
  googlePlay: 'https://play.google.com/store/apps/details?id=dev.milanko.dartcad',
  microsoftStore: 'https://apps.microsoft.com/detail/9p7h4zjnw8zp',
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

  function detectDownloadPlatform(nav) {
    var platform = (nav.userAgentData && nav.userAgentData.platform) || nav.platform || '';
    var device = platform + ' ' + (nav.userAgent || '');
    if (/android/i.test(device)) return 'android';
    // Safari on iPad can identify itself as a desktop Mac.
    if (/iphone|ipad|ipod/i.test(device) || (/mac/i.test(platform) && nav.maxTouchPoints > 1)) return 'ios';
    if (/windows|win32|win64/i.test(device)) return 'windows';
    if (/mac/i.test(device)) return 'macos';
    // The direct Linux builds are for x86-64 desktops only.
    if (/cros|chrome os|arm|aarch64|i[3-6]86/i.test(device)) return 'web';
    if (/linux|x11/i.test(device)) return 'linux';
    return 'web';
  }

  // Use the live links configured above. Without JS the full list stays open.
  function arrangeDownloads(platform) {
    var download = document.getElementById('download');
    var recommended = document.getElementById('recommendedDownloads');
    var other = document.getElementById('otherDownloads');
    if (!download || !recommended || !other) return;

    var selector = '[data-platform="' + platform + '"]';
    var card = other.querySelector('.dl-card' + selector);
    if (!card) return;
    recommended.appendChild(card);
    other.querySelectorAll('.store-badge[href]' + selector).forEach(function (badge) {
      recommended.appendChild(badge);
    });
    if (!card.href) {
      // Keep the native status visible and give visitors a working alternative.
      var browser = document.querySelector('.hero-cta a[href="https://app.dart-cad.com"]');
      if (browser) recommended.appendChild(browser.cloneNode(true));
    }
    download.dataset.detectedPlatform = platform;
    recommended.hidden = false;
    other.open = false;
  }

  arrangeDownloads(detectDownloadPlatform(navigator));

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
