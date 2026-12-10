(function () {
  if (window.__lumenAnnotInstalled) return;
  window.__lumenAnnotInstalled = true;

  const CTX_LEN = 60;

  window.__lumenCaptureHighlight = function () {
    const sel = window.getSelection();
    if (!sel || sel.rangeCount === 0 || sel.isCollapsed) return;
    const rawText = sel.toString();
    const text = __lumenNormalizeText(rawText);
    if (text.length < 3) return;

    let prefix = '';
    let suffix = '';
    try {
      const built = __lumenBuildHaystack();
      const full = built.normalized;
      const idx = full.indexOf(text);
      if (idx >= 0) {
        prefix = full.substring(Math.max(0, idx - CTX_LEN), idx);
        suffix = full.substring(idx + text.length, idx + text.length + CTX_LEN);
      }
    } catch (_) {}

    try {
      window.webkit.messageHandlers.annotation.postMessage({
        action: 'create',
        url: window.location.href,
        text: text,
        prefix: prefix,
        suffix: suffix,
      });
    } catch (_) {}

    sel.removeAllRanges();
  };
})();
