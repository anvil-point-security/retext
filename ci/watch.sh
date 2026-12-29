#!/bin/bash
# Run one test and dump what the Chromium processes are doing 4 s into it.
xvfb-run -a -s "-screen 0 1024x768x24" python -m unittest -v \
  tests.test_webenginepreview_links.WebEnginePreviewLinksTest.test_localHtmlInIframeCannotReadLocalFiles &
p=$!
sleep 3
for pid in $(pgrep -f 'QtWebEngineProcess|unittest'); do
  echo "##### $pid $(tr '\0' ' ' < /proc/$pid/cmdline | cut -c1-400)"
  grep -E '^(State|Seccomp|NoNewPrivs|voluntary)' /proc/$pid/status
  for t in /proc/$pid/task/*; do echo "$(basename $t) $(cat $t/comm) $(sudo cat $t/wchan) $(sudo cat $t/syscall)"; done
  if grep -q '^State:.*running' /proc/$pid/status && ! grep -aq unittest.*Links /proc/$pid/cmdline; then
    sudo timeout 60 gdb -p $pid -batch -ex 'set pagination off' -ex 'thread 1' -ex 'bt 60' -ex 'info proc mappings' 2>&1 | grep -E '^(Thread|#)|fontconfig|WebEngineCore|\.ttf|libQt6' | cut -c1-240 | head -120
  fi
done
wait $p
