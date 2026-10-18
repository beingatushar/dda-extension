// content.js - Runs in MAIN world on DDA pages to unlock restricted inputs & shortcuts
(function () {
  function unlockPageRestrictions() {
    try {
      document.onkeydown = null;
      document.oncontextmenu = null;
      document.oncopy = null;
      document.oncut = null;
      document.onpaste = null;

      const $ = window.jQuery || window.$;
      if ($) {
        $('body, input, textarea, select').off('contextmenu copy cut paste drop');
      }

      const fields = document.querySelectorAll('input, textarea');
      for (const el of fields) {
        el.onpaste = null;
        el.oncopy = null;
        el.oncut = null;
        el.ondrop = null;
        if (el.getAttribute('onpaste')) el.removeAttribute('onpaste');
        if (el.getAttribute('oncopy')) el.removeAttribute('oncopy');
        if (el.getAttribute('oncut')) el.removeAttribute('oncut');
      }
    } catch (_) {
      // Ignore errors on non-form pages
    }
  }

  unlockPageRestrictions();
  document.addEventListener('DOMContentLoaded', unlockPageRestrictions);
})();
