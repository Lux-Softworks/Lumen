try {
  var t0 = performance.now();
  var meta = document.querySelector('meta[name="theme-color"]');
  if (meta) {
    return meta.content;
  }

  function getBg(element) {
    if (!element) return null;
    var style = window.getComputedStyle(element);
    var color = style.backgroundColor;
    if (color === 'rgba(0, 0, 0, 0)' || color === 'transparent') return null;
    return color;
  }

  var elements = document.elementsFromPoint(window.innerWidth / 2, 5);
  var limit = Math.min(elements.length, 8);
  for (var i = 0; i < limit; i++) {
    if (performance.now() - t0 > 250) break;
    var bg = getBg(elements[i]);
    if (bg) return bg;
  }

  var bodyColor = getBg(document.body);
  if (bodyColor) return bodyColor;

  var htmlColor = getBg(document.documentElement);
  if (htmlColor) return htmlColor;

  return 'white';
} catch (e) {
  return 'white';
}
