#!/bin/sh
# Guard: tools/save-log.sh masks MAC addresses (the log gets pasted into public
# issues) and still tells "no RTW lines" apart from a log that was saved.

set -eu

cd "$(dirname "$0")/.."
SCRIPT="$PWD/tools/save-log.sh"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir "$WORK/bin" "$WORK/run"

# Fakes: root, and a kernel log with and without RTW lines.
printf '#!/bin/sh\necho 0\n' > "$WORK/bin/id"
cat > "$WORK/bin/dmesg" <<'DEOF'
#!/bin/sh
echo '[    1.000000] usb 1-1: new high-speed USB device'
echo '[   12.345678] RTW: 8821au MAC addr: 00:11:22:AA:bb:CC bssid=de:ad:be:ef:00:01'
echo '[   12.345679] RTW: no address here'
DEOF
chmod +x "$WORK/bin/id" "$WORK/bin/dmesg"

fail=0
cd "$WORK/run"

PATH="$WORK/bin:$PATH" sh "$SCRIPT" > "$WORK/out" 2>&1
if grep -qF '00:11:22:xx:xx:xx' rtw.log && grep -qF 'de:ad:be:xx:xx:xx' rtw.log \
	&& ! grep -qiE 'AA:bb|ef:00' rtw.log && ! grep -q 'new high-speed' rtw.log; then
	echo "ok   - MAC addresses are masked and non-RTW lines are dropped"
else
	echo "FAIL - rtw.log content:"
	sed 's/^/       /' rtw.log
	fail=1
fi

printf '#!/bin/sh\necho "[    1.0] nothing relevant"\n' > "$WORK/bin/dmesg"
if PATH="$WORK/bin:$PATH" sh "$SCRIPT" > "$WORK/out" 2>&1 && grep -q 'No RTW lines' "$WORK/out" \
	&& [ ! -s rtw.log ]; then
	echo "ok   - no RTW lines is reported, not saved as success"
else
	echo "FAIL - expected the 'No RTW lines' message:"
	sed 's/^/       /' "$WORK/out"
	fail=1
fi

exit "$fail"
