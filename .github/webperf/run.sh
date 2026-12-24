#!/bin/bash
# what to measure this time (run by webperf.yml on the Mac). new.patch, if there, is the change being tested against index.html
set -u; mkdir -p out; cp index.html new.html; [ -f .github/webperf/new.patch ] && patch new.html .github/webperf/new.patch
NEW=new.html python3 .github/webperf/serve.py index.html jsm.js out "$SIM" > out/serve.log 2>&1 & S=$!
sleep 2
go() { # name, seconds to wait at most, query
  xcrun simctl openurl "$SIM" "http://127.0.0.1:8123/?name=$1&$3"
  for i in $(seq 1 "$2"); do { [ "${3#mode=poses}" = "$3" ] && [ -f "out/$1.json" ]; } || { [ "${3#mode=poses}" != "$3" ] && [ -f "out/$1-poses.json" ]; } || [ -f out/fail.json ] && break; sleep 1; done; echo "$1 done $(date +%T)"; }
xcrun simctl openurl "$SIM" "http://127.0.0.1:8123/songs/x"; sleep 20      # Safari's first start
xcrun simctl io "$SIM" screenshot out/start.png
go old 40 "mode=step&rounds=3&v=base"; xcrun simctl io "$SIM" screenshot out/start2.png
go new 200 "mode=step&rounds=3&new=1&v=base,height,cov,ks,bowx,glcv,text,ctl,art,scale"
go abold 40 "mode=ab&rounds=5&v=base"
go abnew 40 "mode=ab&rounds=5&v=base&new=1"
xcrun simctl terminate "$SIM" com.apple.mobilesafari
for k in WebKitDebugCompositingRepaintCountersVisible WebKitDebugCompositingBordersVisible WebKit2CompositingRepaintCountersVisible WebKitCompositingRepaintCountersVisible WebKitDebugShowRepaintCounter; do
  xcrun simctl spawn "$SIM" defaults write -g $k -bool YES; xcrun simctl spawn "$SIM" defaults write com.apple.mobilesafari $k -bool YES; done
go cnew 40 "mode=count&new=1"
kill $S; cat out/serve.log
