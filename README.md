# Piper TTS for Mumble (Steam Deck / SteamOS)

Makes Mumble's text-to-speech use a natural-sounding [Piper](https://github.com/OHF-Voice/piper1-gpl) neural voice instead of eSpeak's robotic one.
Piper is added to speech-dispatcher as a voice engine and set as the default. The Mumble Flatpak then uses it automatically.

## Recreate

```bash
git clone <this-repo-url> ~/piper-mumble-tts   # or download the ZIP from GitHub and unpack it
bash ~/piper-mumble-tts/install.sh
```

Then **fully quit Mumble** (tray icon → Quit), start it again, and check that
Settings → Messages has *Text-To-Speech* ticked for the message types you want.

The script:
1. Installs `piper-tts` with `pip --user` (provides `~/.local/bin/piper`).
2. Downloads the `en_US-libritts_r-medium` voice (~78 MB) to `~/piper-voices/` from
   the official [rhasspy/piper-voices](https://huggingface.co/rhasspy/piper-voices) repo and checks its SHA-256 checksum.
3. Copies `config/speech-dispatcher/` into `~/.config/speech-dispatcher/` (it backs up any existing files as `*.bak`).
4. Restarts speech-dispatcher through systemd and plays a test sentence.

## Files

| File | Purpose |
|---|---|
| `config/speech-dispatcher/speechd.conf` | Adds the `piper` module and sets `DefaultModule piper` |
| `config/speech-dispatcher/modules/piper-generic.conf` | Runs `piper` to make a WAV file, plays it with `paplay`. `-s 10` picks the speaker |

## Tips and gotchas

- **Change the voice or speaker:** edit `-s 10` (the LibriTTS model has many speakers) or the `-m` model path in `piper-generic.conf`. Then reload as described below.
- **Reload after config changes:** always use
  ```bash
  systemctl --user restart speech-dispatcher.socket speech-dispatcher.service
  ```
  and then restart Mumble. **Don't `pkill speech-dispatcher`:** the next `spd-say` would start a temporary copy that takes over the systemd socket and exits when idle.
  `spd-say` still works because it can start its own copy, but Mumble in its Flatpak sandbox can't, so its text-to-speech goes silent.
- Mumble only connects to speech-dispatcher when it starts, so restart Mumble after restarting speech-dispatcher.
- Quick tests: `spd-say "hello"`, `spd-say -O` (lists engines), `spd-say -o piper -L` (lists voices).
