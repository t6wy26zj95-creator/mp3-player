#!/bin/bash
# what to measure this time (run by webperf.yml on the Mac). new.patch, if there, is the change being tested against index.html
set -u; mkdir -p out; cp index.html new.html; [ -f .github/webperf/new.patch ] && patch new.html .github/webperf/new.patch
NEW=new.html python3 .github/webperf/serve.py index.html jsm.js out "$SIM" > out/serve.log 2>&1 & S=$!
sleep 2
go() { # name, seconds to wait at most, query
  xcrun simctl openurl "$SIM" "http://127.0.0.1:8123/?name=$1&$3"
  for i in $(seq 1 "$2"); do { [ "${3#mode=poses}" = "$3" ] && [ -f "out/$1.json" ]; } || { [ "${3#mode=poses}" != "$3" ] && [ -f "out/$1-poses.json" ]; } || [ -f out/fail.json ] && break; sleep 1; done; echo "$1 done $(date +%T)"; }
xcrun simctl openurl "$SIM" "http://127.0.0.1:8123/songs/x"; sleep 20      # Safari's first start
go old 40 "mode=step&rounds=2&v=base"
go s1 330 "mode=step&rounds=2&new=1&v=base,height,cov,ks,gl,glcv,bowx,scale,chev,art,text,ctl,strip,sh3,tbox,sub,xtitle,after,art.text.ctl"
go abold 40 "mode=ab&rounds=5&v=base"
go abnew 40 "mode=ab&rounds=5&v=base&new=1"
go old 40 "mode=poses&p=.1,.3,.5,.7,.9"
go new 40 "mode=poses&new=1&p=.1,.3,.5,.7,.9"
kill $S; cat out/serve.log
