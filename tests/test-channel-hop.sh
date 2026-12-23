#!/bin/sh
# Guard: tools/channel-hop.sh refuses an interface that is not in monitor mode,
# skips channels iw refuses (regulatory domain) and gives up instead of looping
# forever when no channel can be set any more (adapter unplugged).

set -eu

cd "$(dirname "$0")/.."
SCRIPT="$PWD/tools/channel-hop.sh"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir "$WORK/bin"

printf '#!/bin/sh\necho 0\n' > "$WORK/bin/id"
printf '#!/bin/sh\nexit 0\n' > "$WORK/bin/ip"
printf '#!/bin/sh\nexit 0\n' > "$WORK/bin/sleep"
# iw: "info" reports $IW_TYPE; "set channel N" is allowed for 1 and 36 on the
# first cycle only, which stands in for the adapter disappearing.
cat > "$WORK/bin/iw" <<IEOF
#!/bin/sh
echo "iw \$*" >> "$WORK/iw-calls"
if [ "\$3" = info ]; then
	echo "Interface \$2"
	echo "	type \${IW_TYPE:-monitor}"
	exit 0
fi
if [ "\$3" = set ] && [ ! -e "$WORK/gone" ]; then
	case "\$5" in
		1|36) exit 0 ;;
	esac
	exit 1
fi
exit 1
IEOF
chmod +x "$WORK/bin/"*

fail=0
run() { PATH="$WORK/bin:$PATH" bash "$SCRIPT" "$@" > "$WORK/out" 2>&1; }

: > "$WORK/iw-calls"
if ! (IW_TYPE=managed run wlan1) && grep -q 'not in monitor mode' "$WORK/out"; then
	echo "ok   - a managed-mode interface is refused"
else
	echo "FAIL - managed interface was accepted"; fail=1
fi

: > "$WORK/iw-calls"
# Channel 1 and 36 work, everything else is refused; after the first cycle the
# fake iw refuses everything, so the script has to stop on its own.
cat > "$WORK/bin/sleep" <<SEOF
#!/bin/sh
n=\$(wc -l < "$WORK/sleeps" 2>/dev/null || echo 0)
echo x >> "$WORK/sleeps"
[ "\$n" -ge 38 ] && : > "$WORK/gone"
exit 0
SEOF
: > "$WORK/sleeps"
if run wlan1 both 0.1; then
	echo "FAIL - script kept going with no usable channel"; fail=1
elif grep -q 'No channel could be set' "$WORK/out" && grep -q 'set channel 165' "$WORK/iw-calls"; then
	echo "ok   - refused channels are skipped and a vanished adapter ends the loop"
else
	echo "FAIL - unexpected result:"; sed 's/^/       /' "$WORK/out"; fail=1
fi

exit "$fail"
