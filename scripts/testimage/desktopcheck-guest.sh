# In the guest (desktopcheck.sh runs it): the desktop is there and stays.  WAIT: seconds between the two looks (default 60).
NAMES="Finder Dock SystemUIServer ControlCenter NotificationCenter"
pids() { for n in $NAMES; do echo "$n $(pgrep -x $n | sort | tr '\n' ' ')"; done; }
fail=0
dmesg -c >/dev/null
before="$(pids)"
sleep "${WAIT:-60}"
after="$(pids)"
for n in $NAMES; do pgrep -qx $n || { echo "FAIL: $n does not run"; fail=1; }; done
[ "$before" = "$after" ] || { echo "FAIL: processes were restarted"; echo "$before"; echo "--"; echo "$after"; fail=1; }
crashes="$(dmesg | grep -E 'exited on signal')"
[ -z "$crashes" ] || { echo "FAIL: crashes in ${WAIT:-60} s:"; echo "$crashes" | tail -10; fail=1; }
sandbox="$(grep -h 'sandbox initialization failed' /var/log/launchd*.log /var/log/session.log 2>/dev/null | sort | uniq -c)"
[ -z "$sandbox" ] || echo "NOTE: sandbox profiles missing: $sandbox"
[ $fail = 0 ] && echo "ok: desktop processes run and stay"
exit $fail
