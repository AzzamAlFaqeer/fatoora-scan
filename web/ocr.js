// Browser OCR for the web build. Runs Tesseract (tesseract.js, WebAssembly)
// inside the page. The receipt image never leaves the device: the OCR
// engine code is fetched from a CDN, the Arabic and English language data
// come from this site's own assets.
(function () {
  var TJS = 'https://cdn.jsdelivr.net/npm/tesseract.js@5.1.1/dist/tesseract.min.js';
  var loading = null;
  function load() {
    if (window.Tesseract) return Promise.resolve();
    if (!loading) {
      loading = new Promise(function (res, rej) {
        var s = document.createElement('script');
        s.src = TJS;
        s.onload = function () { res(); };
        s.onerror = function () { loading = null; rej(new Error('ocr engine download failed')); };
        document.head.appendChild(s);
      });
    }
    return loading;
  }
  window.fatooraOcr = async function (url) {
    await load();
    var base = new URL('assets/assets/tessdata', document.baseURI).href;
    var worker = await window.Tesseract.createWorker('ara+eng', 1, {
      langPath: base,
      gzip: false,
      cacheMethod: 'none',
    });
    try {
      await worker.setParameters({ tessedit_pageseg_mode: '4' });
      var r = await worker.recognize(url);
      return r.data.text || '';
    } finally {
      await worker.terminate();
    }
  };
})();
