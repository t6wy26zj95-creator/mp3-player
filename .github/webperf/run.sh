#!/bin/bash
# what to measure this time (run by webperf.yml on the Mac)
set -u; mkdir -p out
python3 .github/webperf/serve.py index.html jsm.js out "$SIM" > out/serve.log 2>&1 & S=$!
sleep 2
go() { # name, seconds to wait at most, query
  rm -f "out/$1.json"; xcrun simctl openurl "$SIM" "http://127.0.0.1:8123/?name=$1&$3"
  for i in $(seq 1 "$2"); do [ -f "out/$1.json" ] || [ -f "out/$1-poses.json" ] || [ -f out/fail.json ] && break; sleep 1; done; echo "$1 done $(date +%T)"; }
xcrun simctl openurl "$SIM" "http://127.0.0.1:8123/songs/x"; sleep 20      # Safari's first start
go ab1 420 "mode=ab&rounds=6&v=base,bow,u,ks,rad,ring,chev,shadow,svg,gl,height,glassd,refr,mask,glow,btn,strip"
go ab2 260 "mode=ab&rounds=6&v=base,bow+u+ks,bow+u+ks+rad+ring+chev,bow+u+ks+rad+ring+chev+shadow+svg,bow+u+ks+rad+ring+chev+shadow+svg+gl,height+gl+shadow+svg"
go play 160 "mode=ab&rounds=6&play=1&v=base,bow,gl,bow+u+ks+rad+ring+chev"
xcrun simctl openurl "$SIM" "http://127.0.0.1:8123/?mode=loop&secs=24"
for i in $(seq 60); do [ -f out/loop-start.json ] && break; sleep 1; done
ps ax -o pid,command | grep -i "com.apple.WebKit" | grep -v grep | cut -c1-200 > out/procs.txt
for k in GPU WebContent; do for p in $(pgrep -f "com.apple.WebKit.$k"); do sample "$p" 8 -file "out/sample-$k-$p.txt" > /dev/null 2>&1 & done; done
sleep 22
xcrun simctl io "$SIM" screenshot out/end.png
go base 60 "mode=poses"
kill $S; cat out/serve.log
