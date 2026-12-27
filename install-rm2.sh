#!/bin/bash
# Installs dist/rm2/gamespaperkit (./build-rm2.sh) on the rM2 (HOST, for ssh); waits up to WAIT seconds for the tablet to wake.
# Copy to a staging folder, self-check there, and only then into AppLoad's folder. Restarts nothing.
# An older install is kept as /home/root/gamespaperkit.old. Saves are elsewhere and stay.
set -euo pipefail
cd "$(dirname "$0")"
host=${HOST:-rm2-obdo} wait=${WAIT:-0}
t() { ssh -o ConnectTimeout=8 -o BatchMode=yes -o ServerAliveInterval=5 -o ServerAliveCountMax=3 "$host" "$@"; }
end=$((SECONDS + wait))
until t true 2>/dev/null; do [ $SECONDS -lt $end ] || { echo "$host does not answer"; exit 3; }; sleep 10; done
echo "$(date +%T) $host is awake"
t 'test -d /home/root/xovi/exthome/appload && rm -rf /home/root/gamespaperkit.new && mkdir /home/root/gamespaperkit.new'
tar --owner=0 --group=0 -C dist/rm2/gamespaperkit -czf - . | t 'tar -xzf - -C /home/root/gamespaperkit.new'
want=$(cd dist/rm2/gamespaperkit && md5sum backend/entry resources.rcc manifest.json)
got=$(t 'cd /home/root/gamespaperkit.new && md5sum backend/entry resources.rcc manifest.json')
[ "$want" = "$got" ] || { echo "the copy differs"; exit 1; }
t 'cd /home/root/gamespaperkit.new && ./backend/entry --check > /tmp/regames-kit-check.log 2>&1; r=$?; tail -n 1 /tmp/regames-kit-check.log; exit $r' || { echo "self-check failed: not installed"; exit 1; }
t 'a=/home/root/xovi/exthome/appload/gamespaperkit; if [ -d $a ]; then rm -rf /home/root/gamespaperkit.old; mv $a /home/root/gamespaperkit.old; fi; mv /home/root/gamespaperkit.new $a && rm -f /tmp/regames-kit-check.log && ls -la $a'
echo "installed on $host: AppLoad, Reload, then remarkGames"
