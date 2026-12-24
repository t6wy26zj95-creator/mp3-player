#!/bin/bash
# what to measure this time (run by webperf.yml on the Mac). new.patch, if there, is the change being tested against index.html
set -u; mkdir -p out; cp index.html new.html; [ -f .github/webperf/new.patch ] && patch new.html .github/webperf/new.patch
NEW=new.html python3 .github/webperf/serve.py index.html jsm.js out "$SIM" > out/serve.log 2>&1 & S=$!
sleep 2
go() { # name, seconds to wait at most, query
  xcrun simctl openurl "$SIM" "http://127.0.0.1:8123/?name=$1&$3"
  for i in $(seq 1 "$2"); do [ -f "out/$1.json" ] || [ -f "out/$1-poses.json" ] || [ -f out/fail.json ] && break; sleep 1; done; echo "$1 done $(date +%T)"; }
xcrun simctl openurl "$SIM" "http://127.0.0.1:8123/songs/x"; sleep 20      # Safari's first start
go s1 330 "mode=step&rounds=2&v=base,still,still.nowrap,still.wall,still.back,still.glcv,still.art,still.blend,still.flat,still.rows,still.lyr,still.rest,still.clipx,height,bow,u.rad.ring,btn.ks,shadow.svg,gl"
go s2 200 "mode=step&rounds=2&v=base,bow.u.rad.ring.ks.chev,bow.u.rad.ring.ks.chev.shadow.svg,bow.u.rad.ring.ks.chev.shadow.svg.gl,bow.u.rad.ring.ks.chev.height.gl,art.height.gl,ctl.height.gl,text.height.gl,art.text.ctl.height.gl"
go s3 90 "mode=step&rounds=3&v=base&new=1"
kill $S; cat out/serve.log
