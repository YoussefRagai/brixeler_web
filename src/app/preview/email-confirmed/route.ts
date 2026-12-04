export const dynamic = "force-dynamic";

export function GET() {
  const nonce = crypto.randomUUID();
  const csp = [
    "default-src 'none'",
    `script-src 'nonce-${nonce}'`,
    `style-src 'nonce-${nonce}'`,
    "base-uri 'none'",
    "form-action 'none'",
    "frame-ancestors 'none'",
  ].join("; ");

  const html = `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="robots" content="noindex, nofollow">
<title>Email confirmed · Brixeler</title>
<style nonce="${nonce}">
:root { color-scheme: light dark; }
* { box-sizing: border-box; }
body { margin: 0; min-height: 100vh; display: grid; place-items: center; padding: 24px; background: #f4f5f7; color: #111827; font: 16px/1.6 system-ui, -apple-system, "Segoe UI", sans-serif; }
main { width: min(100%, 560px); padding: 32px; border-radius: 16px; background: #ffffff; box-shadow: 0 12px 32px rgb(17 24 39 / 10%); }
h1, h2 { margin: 0 0 12px; font-size: 1.5rem; }
p { margin: 0 0 12px; }
.ar { margin-top: 24px; padding-top: 20px; border-top: 1px solid #e5e7eb; text-align: right; }
@media (prefers-color-scheme: dark) {
  body { background: #0b1120; color: #e5e7eb; }
  main { background: #111827; box-shadow: none; }
  .ar { border-color: #374151; }
}
</style>
</head>
<body>
<main>
<div id="confirmed">
<h1>Email confirmed</h1>
<p>Return to <strong>Brixeler Integration Preview</strong> in Expo Go and sign in.</p>
<section class="ar" lang="ar" dir="rtl">
<h2>تم تأكيد بريدك الإلكتروني</h2>
<p>ارجع إلى <strong>Brixeler Integration Preview</strong> في Expo Go وسجّل الدخول.</p>
</section>
</div>
<div id="failed" hidden>
<h1>Confirmation failed</h1>
<p>Confirmation failed. Return to the preview and request a new email.</p>
<section class="ar" lang="ar" dir="rtl">
<h2>فشل التأكيد</h2>
<p>فشل التأكيد. ارجع إلى المعاينة واطلب بريدًا إلكترونيًا جديدًا.</p>
</section>
</div>
</main>
<script nonce="${nonce}">
(function () {
  var params = new URLSearchParams(window.location.hash.slice(1));
  if (params.has("error") || params.has("error_code")) {
    document.getElementById("confirmed").hidden = true;
    document.getElementById("failed").hidden = false;
  }
  if (window.history && window.history.replaceState) window.history.replaceState(null, "", window.location.pathname);
})();
</script>
</body>
</html>`;

  return new Response(html, {
    status: 200,
    headers: {
      "Cache-Control": "no-store",
      "Content-Type": "text/html; charset=utf-8",
      "Content-Security-Policy": csp,
      "Referrer-Policy": "no-referrer",
      "X-Content-Type-Options": "nosniff",
      "X-Frame-Options": "DENY",
    },
  });
}
