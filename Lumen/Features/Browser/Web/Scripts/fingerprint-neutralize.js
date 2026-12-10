try {
  HTMLCanvasElement.prototype.toDataURL = function () {
    return 'data:,';
  };
} catch (_) {}
try {
  CanvasRenderingContext2D.prototype.getImageData = function (x, y, w, h) {
    var width = w | 0 || 1;
    var height = h | 0 || 1;
    try {
      return new ImageData(width, height);
    } catch (_) {
      return { data: new Uint8ClampedArray(width * height * 4), width: width, height: height };
    }
  };
} catch (_) {}
try {
  WebGLRenderingContext.prototype.getParameter = function () {
    return null;
  };
} catch (_) {}
try {
  if (window.AudioContext && AudioContext.prototype.createOscillator) {
    AudioContext.prototype.createOscillator = function () {
      throw new Error('blocked');
    };
  }
} catch (_) {}
