#!/usr/bin/env bash
# Recreate Piper neural TTS for (Flatpak) Mumble via speech-dispatcher.
# Safe to re-run: existing configs are backed up to *.bak before overwriting.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VOICE_DIR="$HOME/piper-voices"
VOICE="en_US-libritts_r-medium"
VOICE_URL="https://huggingface.co/rhasspy/piper-voices/resolve/main/en/en_US/libritts_r/medium"
VOICE_SHA256="10bb85e071d616fcf4071f369f1799d0491492ab3c5d552ec19fb548fac13195"
SPEECHD_CONF="$HOME/.config/speech-dispatcher"

echo "==> Installing piper-tts (Python, user install)"
if ! command -v "$HOME/.local/bin/piper" >/dev/null 2>&1; then
    python3 -m pip install --user piper-tts \
        || python3 -m pip install --user --break-system-packages piper-tts
else
    echo "    already installed"
fi

echo "==> Downloading voice: $VOICE"
mkdir -p "$VOICE_DIR"
for f in "$VOICE.onnx" "$VOICE.onnx.json"; do
    if [ ! -s "$VOICE_DIR/$f" ]; then
        curl -fL --progress-bar -o "$VOICE_DIR/$f.part" "$VOICE_URL/$f"
        mv "$VOICE_DIR/$f.part" "$VOICE_DIR/$f"
    else
        echo "    $f already present"
    fi
done
echo "$VOICE_SHA256  $VOICE_DIR/$VOICE.onnx" | sha256sum -c -

echo "==> Installing speech-dispatcher config"
mkdir -p "$SPEECHD_CONF/modules"
for f in speechd.conf modules/piper-generic.conf; do
    if [ -f "$SPEECHD_CONF/$f" ] && ! cmp -s "$REPO_DIR/config/speech-dispatcher/$f" "$SPEECHD_CONF/$f"; then
        cp "$SPEECHD_CONF/$f" "$SPEECHD_CONF/$f.bak"
        echo "    backed up existing $f -> $f.bak"
    fi
    cp "$REPO_DIR/config/speech-dispatcher/$f" "$SPEECHD_CONF/$f"
done

echo "==> Restarting speech-dispatcher (via systemd, NOT pkill)"
systemctl --user enable speech-dispatcher.socket >/dev/null 2>&1 || true
systemctl --user restart speech-dispatcher.socket
systemctl --user start speech-dispatcher.service

echo "==> Test"
spd-say -w -o piper "Piper text to speech is set up."

if ! flatpak info info.mumble.Mumble >/dev/null 2>&1; then
    echo
    echo "NOTE: Mumble Flatpak not found. Install it with:"
    echo "    flatpak install flathub info.mumble.Mumble"
fi

cat <<'EOF'

Done. Remaining manual steps:
  1. Fully QUIT Mumble (tray icon -> Quit) and start it again.
  2. Mumble -> Settings -> Messages: tick "Text-To-Speech" for the message types you want read.
EOF
