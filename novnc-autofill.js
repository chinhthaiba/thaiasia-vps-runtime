(function () {
  'use strict';

  var STORAGE_KEY = 'thaiasia_vnc_pw';
  var pw = '';
  var fromSession = false;

  try {
    pw = sessionStorage.getItem(STORAGE_KEY) || '';
    if (pw) fromSession = true;
  } catch (_) {}

  if (!pw) {
    try {
      pw = localStorage.getItem(STORAGE_KEY) || '';
    } catch (_) {}
  }

  if (!pw) return;

  var attempted = false;
  var attemptedAt = 0;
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

  function clearSavedPassword() {
    try { localStorage.removeItem(STORAGE_KEY); } catch (_) {}
    try { sessionStorage.removeItem(STORAGE_KEY); } catch (_) {}
    pw = '';
  }

  function hasAuthFailure() {
    var statusEl = document.getElementById('noVNC_status');
    var statusText = statusEl ? String(statusEl.textContent || '') : '';
    return /authentication failed|authentifizierung fehlgeschlagen|\bfailed\b/i.test(statusText);
  }

  function tick() {
    if (Date.now() > deadline) {
      cleanup();
      return;
    }

    var dlg = document.getElementById('noVNC_credentials_dlg');
    var dlgOpen = Boolean(dlg && dlg.classList.contains('noVNC_open'));

    if (!attempted) {
      if (!dlgOpen) return;
      var pwInput = document.getElementById('noVNC_password_input');
      var submitBtn = document.getElementById('noVNC_credentials_button');
      if (!pwInput || !submitBtn) return;

      attempted = true;
      attemptedAt = Date.now();

      if (fromSession) {
        try { sessionStorage.removeItem(STORAGE_KEY); } catch (_) {}
      }

      pwInput.value = pw;
      pwInput.dispatchEvent(new Event('input', { bubbles: true }));
      pwInput.dispatchEvent(new Event('change', { bubbles: true }));
      submitBtn.click();
      return;
    }

    // After submitting once, wait briefly before checking if auth failed.
    if (Date.now() - attemptedAt < 800) return;

    if (dlgOpen || hasAuthFailure()) {
      clearSavedPassword();
      cleanup();
    }
  }

  function start() {
    tick();

    if (typeof MutationObserver === 'function' && document.documentElement) {
      observer = new MutationObserver(tick);
      observer.observe(document.documentElement, {
        childList: true,
        subtree: true,
        attributes: true,
        attributeFilter: ['class']
      });
    }
    timer = setInterval(tick, 200);
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', start, { once: true });
  } else {
    start();
  }
})();
