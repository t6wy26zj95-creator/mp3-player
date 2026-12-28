#!/bin/bash
# v0.38 (52ef5bd, light held while moving) vs this branch's index.html (v0.39, light live while moving): open/close frame times
set -u; mkdir -p out; git show 52ef5bd:index.html > old.html; cp index.html new.html
NEW=new.html python3 .github/webperf/serve.py old.html jsm.js out "$SIM" > out/serve.log 2>&1 & S=$!
sleep 2
go() { xcrun simctl openurl "$SIM" "http://127.0.0.1:8123/?name=$1&$3"
  for i in $(seq 1 "$2"); do [ -f "out/$1.json" ] || [ -f out/fail.json ] && break; sleep 1; done; echo "$1 done $(date +%T)"; }
xcrun simctl openurl "$SIM" "http://127.0.0.1:8123/songs/x"; sleep 20      # Safari's first start
go warm 60 "mode=ab&rounds=2&v=base&play=1&tilt=1"
for r in 1 2 3; do
  go old$r 60 "mode=ab&rounds=6&v=base&play=1&tilt=1"
  go new$r 60 "mode=ab&rounds=6&v=base&play=1&tilt=1&new=1"
done
go stepold 120 "mode=step&rounds=3&v=base&play=1&tilt=1"
go stepnew 120 "mode=step&rounds=3&v=base&play=1&tilt=1&new=1"
xcrun simctl io "$SIM" screenshot out/end.png
kill $S; cat out/serve.log
