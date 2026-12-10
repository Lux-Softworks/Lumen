(function () {
  var style = document.getElementById('lumen-safe-area-bridge');
  if (!style) {
    style = document.createElement('style');
    style.id = 'lumen-safe-area-bridge';
    document.documentElement.appendChild(style);
  }

  style.textContent = `
        :root {
            --lumen-safe-bottom: 0px;
        }

        [data-lumen-sticky-bottom] {
            bottom: var(--lumen-safe-bottom) !important;
        }

        [data-lumen-fixed]:not([data-lumen-sticky-bottom]) {
            position: sticky !important;
            top: 0px !important;
        }
    `;
})();
