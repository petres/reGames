#!/bin/bash
# Installs dist/rm2/gamespaper (./build-rm2.sh) on the rM2 (HOST, for ssh); waits up to WAIT seconds for the tablet to wake.
# Copy to a staging folder, self-check there, and only then into AppLoad's folder. Restarts nothing.
# An older install is kept as /home/root/gamespaper.old. Saves are elsewhere and stay.
set -euo pipefail
cd "$(dirname "$0")"
host=${HOST:-rm2-obdo} wait=${WAIT:-0}
t() { ssh -o ConnectTimeout=8 -o BatchMode=yes -o ServerAliveInterval=5 -o ServerAliveCountMax=3 "$host" "$@"; }
end=$((SECONDS + wait))
until t true 2>/dev/null; do [ $SECONDS -lt $end ] || { echo "$host does not answer"; exit 3; }; sleep 10; done
echo "$(date +%T) $host is awake"
t 'test -d /home/root/xovi/exthome/appload && rm -rf /home/root/gamespaper.new && mkdir /home/root/gamespaper.new'
tar --owner=0 --group=0 -C dist/rm2/gamespaper -czf - . | t 'tar -xzf - -C /home/root/gamespaper.new'
want=$(cd dist/rm2/gamespaper && md5sum backend/entry resources.rcc manifest.json)
got=$(t 'cd /home/root/gamespaper.new && md5sum backend/entry resources.rcc manifest.json')
[ "$want" = "$got" ] || { echo "the copy differs"; exit 1; }
t 'cd /home/root/gamespaper.new && ./backend/entry --check > /tmp/regames-check.log 2>&1; r=$?; tail -n 1 /tmp/regames-check.log; exit $r' || { echo "self-check failed: not installed"; exit 1; }
t 'a=/home/root/xovi/exthome/appload/gamespaper; if [ -d $a ]; then rm -rf /home/root/gamespaper.old; mv $a /home/root/gamespaper.old; fi; mv /home/root/gamespaper.new $a && rm -f /tmp/regames-check.log && ls -la $a'
echo "installed on $host: AppLoad, Reload, then Games"
