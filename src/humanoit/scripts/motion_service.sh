#!/usr/bin/env bash
# Text to motion: the full model once "Set up text to motion" has finished, saved clips until then.
. /opt/humanoit/scripts/env.sh
MOTION=$HUMANOIT_HOME/Runtimes/text-to-motion
if [ -e "$MOTION/ready" ]; then
    DEVICE=cpu
    nvidia-smi >/dev/null 2>&1 && DEVICE=cuda
    exec "$MOTION/venv/bin/python" /opt/humanoit/motion/service.py --device "$DEVICE"
fi
exec python3 /opt/humanoit/motion/service.py --samples
