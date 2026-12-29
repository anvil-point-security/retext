#!/bin/bash
# Run one test and dump what the Chromium processes are doing 4 s into it.
xvfb-run -a -s "-screen 0 1024x768x24" python -m unittest -v \
  tests.test_webenginepreview_links.WebEnginePreviewLinksTest.test_localHtmlInIframeCannotReadLocalFiles &
p=$!
sleep 4
for pid in $(pgrep -f 'QtWebEngineProcess|unittest'); do
  echo "##### $pid $(tr '\0' ' ' < /proc/$pid/cmdline | cut -c1-400)"
  grep -E '^(State|Seccomp|NoNewPrivs|voluntary)' /proc/$pid/status
  for t in /proc/$pid/task/*; do echo "$(basename $t) $(cat $t/comm) $(sudo cat $t/wchan) $(sudo cat $t/syscall)"; done
  if grep -aq -e '--type=renderer' /proc/$pid/cmdline; then
    sudo timeout 40 gdb -p $pid -batch -ex 'set pagination off' -ex 'thread apply all bt 40' 2>&1 | grep -E '^(Thread|#)' | cut -c1-240 | head -250
  fi
done
wait $p
