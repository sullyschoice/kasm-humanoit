#!/usr/bin/env bash
# Installs NVIDIA ARDY, so the editor's Prompt panel can make any motion instead of saved clips.
. /opt/humanoit/scripts/env.sh
MOTION=$HUMANOIT_HOME/Runtimes/text-to-motion
ARDY_REV=e706e27
trap 'echo; read -rp "Press Enter to close. "' EXIT

cat <<'TEXT'
Text to motion

Humanoit's Prompt panel (Animation > Library > Prompt) has five saved clips. This sets up the full
model, NVIDIA ARDY, which runs in this workspace. You need:

  - about 25 GB of disk space and a persistent profile, or it's gone when the session ends
  - about 16 GB of free memory
  - a free Hugging Face account that Meta has approved for Llama 3 8B. Ask here first:
    https://huggingface.co/meta-llama/Meta-Llama-3-8B-Instruct

ARDY, its model and Llama 3 have their own terms, linked from https://github.com/koblavi/humanoit-ardy

TEXT
read -rp "Continue? [y/N] " answer
[[ $answer == [yY]* ]] || exit 0

set -e
mkdir -p "$MOTION"
export UV_CACHE_DIR=$MOTION/cache UV_PYTHON_INSTALL_DIR=$MOTION/python
if [ ! -e "$MOTION/ardy/pyproject.toml" ]; then
    rm -rf "$MOTION/ardy"
    git clone -q https://github.com/nv-tlabs/ardy "$MOTION/ardy"
    git -C "$MOTION/ardy" checkout -q "$ARDY_REV"
fi
[ -x "$MOTION/venv/bin/python" ] || uv venv --python 3.12 "$MOTION/venv"
# ARDY stops at start-up with PyTorch 2.16
uv pip install --python "$MOTION/venv/bin/python" -e "$MOTION/ardy" "torch<2.16" huggingface_hub
rm -rf "$UV_CACHE_DIR"

echo
echo "Sign in to Hugging Face with an access token from https://huggingface.co/settings/tokens"
"$MOTION/venv/bin/hf" auth login
echo "Checking your access to Llama 3 8B…"
if ! "$MOTION/venv/bin/hf" download meta-llama/Meta-Llama-3-8B-Instruct config.json >/dev/null; then
    echo "Hugging Face didn't allow it. Wait for Meta's approval, then run this again."
    exit 1
fi
touch "$MOTION/ready"
pkill -f '/opt/humanoit/motion/service.py --samples' || true
echo
echo "Done. The first start downloads about 16 GB; follow it in ~/Humanoit/Logs/motion.log."
echo "The Prompt panel is ready when that says so."
