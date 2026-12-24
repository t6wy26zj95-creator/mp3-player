"""Serves a copy of the web player with a test harness in it (nothing here ships). usage: serve.py index.html jsmediatags.js outdir [simulator-id]
Parts of the big player's motion can be switched off while it runs (EX), to see what each one costs in a real browser."""
import http.server, json, os, subprocess, sys, urllib.parse
SRC, JSM, OUT = sys.argv[1:4]; SIM = sys.argv[4] if len(sys.argv) > 4 else ""
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(os.path.dirname(HERE)); os.makedirs(OUT, exist_ok=True)
EXJS = r"""<script>document.documentElement.classList.add("tg");
window.EX = { off: {}, css: { bow: ".xp-bow .bow-fill{filter:none!important}", shadow: "html.bubble .player-wrapper{box-shadow:none!important}", svg: ".bubble-svg{display:none!important}",
  glassd: ".xp-clip .g{display:none!important}", refr: ".xp-clip .g-refr{filter:none!important}", mask:".xp-clip .g{-webkit-mask-image:none!important;mask-image:none!important}", glow: ".xp-art canvas{display:none!important}", btn: ".xp-ctrls .player-btn,.xp-ctrls .player-btn::after{box-shadow:none!important}",
  strip: ".xp-bottom{display:none!important}", allxp: "" },
  set(n) { const on = n === "base" ? [] : n.split("+"); this.off = {}; on.forEach(k => this.off[k] = 1); let s = document.getElementById("exs"); if (!s) { s = document.createElement("style"); s.id = "exs"; document.head.appendChild(s); }
    s.textContent = on.map(k => this.css[k] || "").join("\n"); } };
{ const d = WebGL2RenderingContext.prototype, o = d.drawArrays; d.drawArrays = function () { if (!EX.off.gl) o.apply(this, arguments); };
  const c = CSSStyleDeclaration.prototype, p = c.setProperty; c.setProperty = function (k, v, i) { if ((k === "--u" && EX.off.u) || (k === "--ks" && EX.off.ks) || (k === "--chev" && EX.off.chev)) return; return p.call(this, k, v, i); }; }
</script>"""
SUBS = [  # switches for things set straight on styles
 ('art.style.borderRadius = (lerp(12, 18, G) / s)', 'if (!EX.off.rad) art.style.borderRadius = (lerp(12, 18, G) / s)'),
 ('clip.style.boxShadow = G < 1 ?', 'if (!EX.off.ring) clip.style.boxShadow = G < 1 ?'),
 ('wrap.style.height = (playY +', 'if (!EX.off.height) wrap.style.height = (playY +'),
 ('XR.style.color = P >= 1', 'if (!EX.off.chev) XR.style.color = P >= 1'),
]
def page():
    s = open(SRC, encoding="utf-8").read()
    for a, b in SUBS:
        if s.count(a) == 1: s = s.replace(a, b)
        else: print("no switch for", a, flush=True)
    s = s.replace("<style>", '<script src="/jsm.js"></script>' + EXJS + "<style>", 1)
    s = s.replace("https://raw.githubusercontent.com/t6wy26zj95-creator/mp3-player/main/walls/", "/walls/")
    s = s.replace('"https://macawp3.duckdns.org"', '"/none"')
    i = s.rindex("</body>"); return (s[:i] + '<script src="/harness.js"></script>' + s[i:]).encode()
class H(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def out(self, b, t="text/plain", code=200):
        self.send_response(code); self.send_header("Content-Type", t); self.send_header("Content-Length", str(len(b))); self.send_header("Cache-Control", "no-store"); self.end_headers(); self.wfile.write(b)
    def do_GET(self):
        p = urllib.parse.urlparse(self.path).path
        f = {"/jsm.js": JSM, "/harness.js": HERE + "/harness.js"}.get(p)
        if p == "/": return self.out(page(), "text/html; charset=utf-8")
        if p.startswith("/songs/"): f = ROOT + "/.github/test-songs/" + os.path.basename(p)
        if p.startswith("/walls/"): f = ROOT + "/walls/" + os.path.basename(p)
        if f and os.path.exists(f): return self.out(open(f, "rb").read(), {"js": "text/javascript", "mp3": "audio/mpeg", "jpg": "image/jpeg"}[f.rsplit(".", 1)[1]])
        self.out(b"", code=404)
    def do_POST(self):
        o = json.loads(self.rfile.read(int(self.headers["Content-Length"])) or b"{}")
        if self.path == "/shot":
            if SIM: subprocess.run(["xcrun", "simctl", "io", SIM, "screenshot", f"{OUT}/{os.path.basename(o['name'])}.png"], capture_output=True)
        elif self.path == "/result": json.dump(o, open(f"{OUT}/{os.path.basename(o['name'])}.json", "w")); print("RESULT", o["name"], flush=True)
        else: print("LOG", json.dumps(o)[:600], flush=True)
        self.out(b"ok")
http.server.ThreadingHTTPServer(("127.0.0.1", int(os.environ.get("PORT", 8123))), H).serve_forever()
