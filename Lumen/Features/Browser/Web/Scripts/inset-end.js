(function () {
  function tagElements() {
    var all = document.querySelectorAll('*');
    for (var i = 0; i < all.length; i++) {
      var el = all[i];
      var pos = window.getComputedStyle(el).position;
      if (pos !== 'fixed' && pos !== 'sticky') continue;

      var rect = el.getBoundingClientRect();

      el.setAttribute('data-lumen-fixed', 'true');

      if (
        !el.hasAttribute('data-lumen-sticky-bottom') &&
        rect.bottom > (window.innerHeight * 2) / 3
      ) {
        el.setAttribute('data-lumen-sticky-bottom', 'true');
      }
    }
  }

  tagElements();

  var observer = new MutationObserver(function () {
    tagElements();
  });
  observer.observe(document.documentElement, {
    childList: true,
    subtree: true,
    attributes: true,
    attributeFilter: ['style', 'class'],
  });

  setTimeout(tagElements, 500);
  setTimeout(tagElements, 1500);
})();
