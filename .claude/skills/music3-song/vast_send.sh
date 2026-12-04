#!/bin/bash
# Send a Music 3 run to a rented Vast.ai instance and start generation in the background (survives SSH disconnects).
# usage: vast_send.sh <host> <port> <run_dir> [--no-speedtest]
#   <host>/<port>: the instance's Direct SSH Connect command (ssh -p <port> root@<host>)
#   <run_dir>: 03_SCRIPTS/<run> (reads <run_dir>/music3/jobs.json)
# It first prints GPU / RAM / disk and measures the HuggingFace download speed (the listed bandwidth is not
# reliable: if it is not tens of MB/s, destroy the instance and rent another before the 54 GB download).
# Progress:  ssh -p <port> root@<host> 'grep -E "saved in|SAVE FAILED|setup done|loaded|offload|ALL DONE|Error" /content/music3.log; cat /content/music3.done 2>/dev/null'
set -eu
HOST=$1; PORT=$2; RUN=${3%/}; SPEED=${4:-}
JOBS="$RUN/music3/jobs.json"
[ -f "$JOBS" ] || { echo "missing $JOBS"; exit 1; }
HERE="$(cd "$(dirname "$0")" && pwd)"
SSH="ssh -p $PORT -o StrictHostKeyChecking=accept-new root@$HOST"
$SSH "mkdir -p /content && nvidia-smi --query-gpu=name,memory.total --format=csv,noheader && free -g | sed -n 2p && df -h /content | tail -1"
if [ "$SPEED" != "--no-speedtest" ]; then
  echo "HF download speed (first 500 MB of flowmatching_vae.pth):"
  $SSH "curl -sL -r 0-524287999 -o /dev/null -w '%{speed_download}' https://huggingface.co/MiniMaxAI/MiniMax-Music3/resolve/main/flowmatching_vae.pth | awk '{printf \"  %.0f MB/s\n\", \$1/1e6}'"
fi
scp -P "$PORT" "$HERE/music3_gen.py" "root@$HOST:/content/music3_gen.py"
scp -P "$PORT" "$JOBS" "root@$HOST:/content/music3_jobs.json"
# Vast.ai PyTorch images keep torch in /venv/main (not the system python)
$SSH "rm -f /content/music3.done; cd /content && export PATH=/venv/main/bin:\$PATH MUSIC3_ROOT=/content && nohup python -u music3_gen.py >> /content/music3.log 2>&1 &"
echo "started. progress: $SSH tail -f /content/music3.log"
