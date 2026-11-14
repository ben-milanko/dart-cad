/*
 * DartCAD site: header, mobile menu, scroll reveal and store links.
 *
 * STORE LINKS: the one place to fill in when DartCAD reaches a store.
 * Until a URL is set, its badge links to the GitHub repository and shows a
 * "Coming soon" label (the label text is localized via i18n key dl_soon).
 * Setting a URL here makes that badge point to the store and drops the label.
 */
var DARTCAD_STORE_URLS = {
  appStore: '',        // iOS / iPadOS App Store
  macAppStore: '',     // Mac App Store
  googlePlay: '',      // Google Play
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
