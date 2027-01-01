'use strict';

(function () {
  // Мобильное меню. Форм сбора обратной связи на сайте нет.
  var toggle = document.querySelector('[data-nav-toggle]');
  var nav = document.getElementById('site-nav');
  if (toggle && nav) {
    toggle.addEventListener('click', function () {
      var open = nav.classList.toggle('nav-open');
      toggle.setAttribute('aria-expanded', open ? 'true' : 'false');
    });
    nav.addEventListener('click', function (event) {
      if (event.target && event.target.tagName === 'A') {
        nav.classList.remove('nav-open');
        toggle.setAttribute('aria-expanded', 'false');
      }
    });
  }

  // Аналитика: только после явного согласия и только если задан ID.
  var analyticsId = document.documentElement.getAttribute('data-analytics-id');
  if (analyticsId) {
    var key = 'fitsintez_analytics_consent';
    var stored = '';
    try {
      stored = localStorage.getItem(key) || '';
    } catch (error) {
      stored = '';
    }

    function loadMetrika() {
      if (window.__fitsintezMetrikaLoaded) return;
      window.__fitsintezMetrikaLoaded = true;
      var script = document.createElement('script');
      script.async = true;
      script.src = 'https://mc.yandex.ru/metrika/tag.js';
      script.onload = function () {
        if (typeof window.ym === 'function') {
          window.ym(Number(analyticsId), 'init', {
            clickmap: true,
            trackLinks: true,
            accurateTrackBounce: true,
            webvisor: false
          });
        }
      };
      document.head.appendChild(script);
    }

    function remember(value) {
      try {
        localStorage.setItem(key, value);
      } catch (error) {
        // Приватный режим: согласие действует до перезагрузки страницы.
      }
    }

    function showBanner() {
      if (document.getElementById('cookie-banner')) return;
      var banner = document.createElement('div');
      banner.id = 'cookie-banner';
      banner.className = 'cookie-banner';
      banner.setAttribute('role', 'region');
      banner.setAttribute('aria-label', 'Согласие на аналитику');
      var text = document.createElement('p');
      text.textContent =
        'Мы хотим подключить веб-аналитику, чтобы понимать, какие разделы полезны. Она загрузится только после вашего согласия. Данные из переписки по email в аналитику не передаются.';
      var actions = document.createElement('div');
      actions.className = 'actions';
      var accept = document.createElement('button');
      accept.type = 'button';
      accept.className = 'button button-small';
      accept.textContent = 'Разрешить аналитику';
      accept.addEventListener('click', function () {
        remember('accepted');
        banner.remove();
        loadMetrika();
      });
      var decline = document.createElement('button');
      decline.type = 'button';
      decline.className = 'button button-small button-ghost';
      decline.textContent = 'Не разрешать';
      decline.addEventListener('click', function () {
        remember('declined');
        banner.remove();
      });
      actions.appendChild(accept);
      actions.appendChild(decline);
      banner.appendChild(text);
      banner.appendChild(actions);
      document.body.appendChild(banner);
    }

    if (stored === 'accepted') {
      loadMetrika();
    } else if (stored !== 'declined') {
      showBanner();
    }
  }
})();
