(function () {
  'use strict';

  var STORAGE_KEY = 'thaiasia_vnc_pw';
  var pw = '';
  try {
    pw = sessionStorage.getItem(STORAGE_KEY) || '';
  } catch (_) {
    return;
  }
  if (!pw) return;

  var done = false;
  var observer = null;
  var timer = null;
  var deadline = Date.now() + 15000;

  function cleanup() {
    if (observer) {
      try { observer.disconnect(); } catch (_) {}
      observer = null;
    }
    if (timer) {
      clearInterval(timer);
      timer = null;
    }
  }

  function tryFill() {
    if (done) return;
    if (Date.now() > deadline) {
      done = true;
      try { sessionStorage.removeItem(STORAGE_KEY); } catch (_) {}
      cleanup();
      return;
    }

    var dlg = document.getElementById('noVNC_credentials_dlg');
    if (!dlg || !dlg.classList.contains('noVNC_open')) return;

    var pwInput = document.getElementById('noVNC_password_input');
    var submitBtn = document.getElementById('noVNC_credentials_button');
    if (!pwInput || !submitBtn) return;

    done = true;
    try { sessionStorage.removeItem(STORAGE_KEY); } catch (_) {}
    cleanup();

    pwInput.value = pw;
    pwInput.dispatchEvent(new Event('input', { bubbles: true }));
    pwInput.dispatchEvent(new Event('change', { bubbles: true }));
    pw = '';
    submitBtn.click();
  }

  function start() {
    tryFill();
    if (done) return;

    if (typeof MutationObserver === 'function' && document.documentElement) {
      observer = new MutationObserver(tryFill);
      observer.observe(document.documentElement, {
        childList: true,
        subtree: true,
        attributes: true,
        attributeFilter: ['class']
      });
    }
    timer = setInterval(tryFill, 200);
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', start, { once: true });
  } else {
    start();
  }
})();
