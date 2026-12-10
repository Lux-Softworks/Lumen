enum FingerprintingScript {
    static let source: String = """
        (function() {
            function getScriptUrl() {
                try { throw new Error(); } catch(e) {
                    var stack = e.stack || '';
                    var match = stack.match(/https?:\\/\\/[^\\s:"']+/);
                    if (match) return match[0];
                }
                return window.location.href;
            }

            function report(api) {
                window.webkit.messageHandlers.fingerprintObserver.postMessage({
                    pageUrl: window.location.href,
                    scriptUrl: getScriptUrl(),
                    api: api
                });
            }

            var origToDataURL = HTMLCanvasElement.prototype.toDataURL;
            HTMLCanvasElement.prototype.toDataURL = function() {
                report('canvas.toDataURL');
                return origToDataURL.apply(this, arguments);
            };

            var origGetImageData = CanvasRenderingContext2D.prototype.getImageData;
            CanvasRenderingContext2D.prototype.getImageData = function() {
                report('getImageData');
                return origGetImageData.apply(this, arguments);
            };

            var origGetParameter = WebGLRenderingContext.prototype.getParameter;
            WebGLRenderingContext.prototype.getParameter = function() {
                report('webgl.getParameter');
                return origGetParameter.apply(this, arguments);
            };

            if (window.AudioContext) {
                var origCreateOscillator = AudioContext.prototype.createOscillator;
                AudioContext.prototype.createOscillator = function() {
                    report('createOscillator');
                    return origCreateOscillator.apply(this, arguments);
                };
            }
        })();
        """
}
