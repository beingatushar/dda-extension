// Runs in MAIN world on DDA pages
(function () {
  try {
    // Unlock keyboard shortcuts (Ctrl+V, F12, Ctrl+Shift+I, F5) and right-click menu
    document.onkeydown = null;
    if (window.jQuery) {
      window.jQuery("body").off("contextmenu");
    }
  } catch (e) {
    // Ignore errors
  }
})();
