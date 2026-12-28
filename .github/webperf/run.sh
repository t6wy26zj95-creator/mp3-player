#!/bin/bash
# does the cover's rim line turn with the light in real iPhone Safari? v0.38 (52ef5bd, repainted) vs this branch (turned layer)
set -u; mkdir -p out; git show 52ef5bd:index.html > old.html; cp index.html new.html
NEW=new.html python3 .github/webperf/serve.py old.html jsm.js out "$SIM" > out/serve.log 2>&1 & S=$!
sleep 2
go() { xcrun simctl openurl "$SIM" "http://127.0.0.1:8123/?name=$1&$3"
  for i in $(seq 1 "$2"); do [ -f "out/$1.json" ] || [ -f out/fail.json ] && break; sleep 1; done; echo "$1 done $(date +%T)"; }
xcrun simctl openurl "$SIM" "http://127.0.0.1:8123/songs/x"; sleep 20      # Safari's first start
go oldrim 150 "mode=rim"
go newrim 150 "mode=rim&new=1"
kill $S; cat out/serve.log
