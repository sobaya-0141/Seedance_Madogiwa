#!/bin/bash
# Download finished Music 3 takes (and the log) from a Vast.ai instance into <run_dir>/out/.
# usage: vast_fetch.sh <host> <port> <run_dir>
# Safe while generation is still going (fetches what is done so far). Prints music3.done (OK / FAIL) when it ended.
# After the final fetch, DESTROY the instance in the Vast.ai console — a stopped instance still bills for its disk.
set -eu
HOST=$1; PORT=$2; RUN=${3%/}
mkdir -p "$RUN/out" "$RUN/music3"
SSH="ssh -p $PORT -o StrictHostKeyChecking=accept-new root@$HOST"
for f in $($SSH "cd /content/music3_out 2>/dev/null && ls | grep -E '^[0-9]{2}_.*\.(wav|npy)$' | grep -v '\.part\.wav$'" || true); do
  [ -f "$RUN/out/$f" ] || scp -P "$PORT" "root@$HOST:/content/music3_out/$f" "$RUN/out/"
done
scp -P "$PORT" "root@$HOST:/content/music3.log" "$RUN/music3/remote_music3.log" || true
echo "done marker: $($SSH 'cat /content/music3.done 2>/dev/null || echo running')"
ls -la "$RUN/out"
