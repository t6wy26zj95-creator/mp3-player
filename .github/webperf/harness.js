/* Runs inside the page (real iPhone WebKit in the simulator, or Chromium): opens and closes the big player over and over,
   switching one part off at a time, and reports how long the frames take. See serve.py. */
(async () => {
  const q = new URLSearchParams(location.search), sleep = ms => new Promise(r => setTimeout(r, ms));
  const post = (path, o) => fetch(path, { method: "POST", body: JSON.stringify(o) }).then(r => r.text()).catch(() => "");
  addEventListener("error", e => post("/log", { err: String(e.message), line: e.lineno }));
  try {
    const W = +(q.get("rounds") || 6), files = [];
    for (let i = 1; i <= 4; i++) files.push(new File([await (await fetch(`/songs/${i}.mp3`)).blob()], i + ".mp3", { type: "audio/mpeg" }));
    showPlayerUI(); for (const f of files) await addFile(f);
    tracks.sort(cmpTracks); restored = true; renderAlbums(); renderPlaylist();
    const lng = tracks[0], c = document.createElement("canvas"), x = c.getContext("2d"); c.width = c.height = 1000;   // a detailed 1000 px cover, like the bot's songs have
    for (let i = 0; i < 1600; i++) { x.fillStyle = `hsl(${(i * 47) % 360},${40 + i % 50}%,${20 + (i * 7) % 55}%)`; x.fillRect((i * 173) % 1000, (i * 311) % 1000, 40 + (i * 13) % 130, 30 + (i * 29) % 110); }
    const art = URL.createObjectURL(await new Promise(r => c.toBlob(r, "image/jpeg", .9)));
    tracks.forEach((t, i) => { t.art = art; t.title = ["Violet", "Miss World", "Plump", "Asking for It"][i]; t.artist = "Hole"; t.album = "Live Through This"; t.year = 1994; });
    renderAlbums(); renderPlaylist(); if (q.get("title")) lng.title = q.get("title");
    loadTrack(lng.id, false); await sleep(600); seekTo(8);
    for (let i = 0; i < 60 && !document.documentElement.classList.contains("gl-solid"); i++) await sleep(250);
    await sleep(2500);
    if (q.get("play")) { Object.defineProperty(audio, "paused", { get: () => false }); startPulse(); await sleep(500); }
    if (q.get("tilt")) { const t0 = performance.now(); setInterval(() => { const t = (performance.now() - t0) / 1000, e = new Event("deviceorientation"); e.beta = 40 + 5 * Math.sin(t * 1.3); e.gamma = 7 * Math.sin(t * .9); dispatchEvent(e); }, 20); await sleep(500); }
    const info = { ua: navigator.userAgent, dpr: devicePixelRatio, w: innerWidth, h: innerHeight, cls: document.documentElement.className, tracks: tracks.length, cover: !!artOf(lng) };
    await post("/log", { info });
    const mode = q.get("mode") || "ab";
    const run = async open => {                                        // one opening or closing: every frame's time, from the call to 0.9 s after
      const t = [], js = []; let on = true;
      const tick = now => { if (!on) return; t.push(performance.now()); requestAnimationFrame(tick); };
      const a = performance.now(); requestAnimationFrame(tick);
      open ? XP.open() : XP.close(); const b = performance.now();
      while (performance.now() - a < 900) await sleep(30);
      on = false; const d = t.map((x, i) => x - (i ? t[i - 1] : a));
      return { prep: b - a, n: t.filter(x => x - a < 650).length, max: Math.max(...d), slow: d.filter(x => x > 25).length, d: d.map(x => +x.toFixed(1)) };
    };
    if (mode === "ab") {
      const names = (q.get("v") || "base").split(","), R = {};
      for (let r = 0; r < W; r++) for (const n of names) {
        EX.set(n); await sleep(250);
        const o = await run(true); await sleep(350); const c = await run(false); await sleep(350);
        if (r || W === 1) (R[n] = R[n] || []).push([o, c]);             // the first round only warms things up
      }
      const med = a => a.sort((x, y) => x - y)[a.length >> 1], avg = a => a.reduce((x, y) => x + y, 0) / a.length, out = {};
      for (const n of names) { const g = i => ({ frames: +avg(R[n].map(x => x[i].n)).toFixed(1), prep: +med(R[n].map(x => x[i].prep)).toFixed(1), max: +med(R[n].map(x => x[i].max)).toFixed(1), slow: +avg(R[n].map(x => x[i].slow)).toFixed(1), d: R[n][0][i].d.slice(0, 40) });
        out[n] = { open: g(0), close: g(1) }; }
      await post("/result", { name: q.get("name") || "ab", info, out });
    } else if (mode === "step") {                                      // exact steps of the way, one per frame: time and processor use per frame, by process
      const F = +(q.get("f") || 16), names = q.get("v").split(","), R = {}, frame = () => new Promise(r => requestAnimationFrame(r));
      const cpu = async () => JSON.parse(await post("/cpu", {})), dot = document.createElement("div");
      dot.style.cssText = "position:fixed;left:0;top:300px;width:9px;height:9px;background:#fff;will-change:transform;z-index:99"; document.body.appendChild(dot);
      XP.open(); cancelAnimationFrame(XP._st.raf); XP._render(0); await sleep(400);
      for (let r = 0; r < W; r++) for (const n of names) {
        EX.set(n); const still = EX.off.still, at = still ? () => {} : XP._render; at(0); await sleep(300); for (let i = 0; i < 3; i++) await frame();
        const c0 = await cpu(), a = performance.now();
        for (let i = 0; i <= 2 * F; i++) { const x = i <= F ? i / F : 2 - i / F; dot.style.transform = `translateX(${x * 300}px)`; at(x * x * (3 - 2 * x)); await frame(); }
        await frame(); const b = performance.now(), c1 = await cpu(), o = { ms: (b - a) / (2 * F + 1) };
        for (const k in c1) o[k] = ((c1[k] - (c0[k] || 0)) * 1000) / (2 * F + 1);
        (R[n] = R[n] || []).push(o);
      }
      const out = {}; for (const n of names) { out[n] = {}; const ks = new Set(R[n].flatMap(Object.keys)); for (const k of ks) out[n][k] = R[n].map(o => +(o[k] || 0).toFixed(1)); }
      await post("/result", { name: q.get("name") || "step", info, step: out });
    } else if (mode === "count") {                                     // with WebKit's repaint counters on (see run.sh): which layers are drawn again, over 40 frames
      XP.open(); cancelAnimationFrame(XP._st.raf); XP._render(0); await sleep(1500); await post("/shot", { name: q.get("name") + "-a" });
      for (let i = 0; i <= 40; i++) { XP._render(.25 + .4 * i / 40); await new Promise(r => requestAnimationFrame(r)); }
      await sleep(400); await post("/shot", { name: q.get("name") + "-b" }); await post("/result", { name: q.get("name"), ok: 1 });
    } else if (mode === "poses") {                                     // held still at exact points of the way, photographed
      const ps = (q.get("p") || "0,.05,.12,.19,.21,.3,.45,.6,.8,.95,1").split(",").map(Number);
      XP.open(); cancelAnimationFrame(XP._st.raf); await sleep(300);
      for (const p of ps) { XP._render(p); await sleep(300); XP._render(p); await sleep(300); await post("/shot", { name: `${q.get("name") || "pose"}-${p}` }); }
      await post("/result", { name: q.get("name") + "-poses", ok: 1 });
    } else if (mode === "rim") {                                       // the cover's light at a few fixed angles, small and big, photographed
      Object.defineProperty(audio, "paused", { get: () => true }); await sleep(1500);
      for (const big of [0, 1]) {
        if (big) { XP.open(); await sleep(1800); }
        for (const a of [0, 90, 180, 270]) { rimA = a; hA = a; startPulse(); await sleep(700); await post("/shot", { name: `${q.get("name")}-${big ? "big" : "small"}-${a}` }); }
      }
      await post("/result", { name: q.get("name"), ok: 1 });
    } else if (mode === "loop") {                                      // keep moving, for a profiler
      EX.set(q.get("v") || "base"); await post("/result", { name: "loop-start", ok: 1 });
      const end = performance.now() + (+(q.get("secs") || 20)) * 1000;
      while (performance.now() < end) { XP.open(); await sleep(700); XP.close(); await sleep(700); }
      await post("/result", { name: "loop-end", ok: 1 });
    }
  } catch (e) { await post("/log", { fail: String(e), stack: String(e.stack) }); await post("/result", { name: "fail", err: String(e) }); }
})();
