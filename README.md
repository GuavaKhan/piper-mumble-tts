# Piper TTS for Mumble on SteamOS

Makes Mumble's text-to-speech use a natural-sounding [Piper](https://github.com/OHF-Voice/piper1-gpl) neural voice instead of eSpeak.
It's set up with one script on SteamOS, using an Arch Linux **distrobox** for Python and Piper.

## Install

On the SteamOS host (Desktop Mode → Konsole):

```bash
gh repo clone GuavaKhan/piper-mumble-tts ~/projects/piper-mumble-tts   # or download install.sh from GitHub
bash ~/projects/piper-mumble-tts/install.sh
```

Then **fully quit Mumble** (tray icon → Quit) and start it again. In Settings → Messages,
tick *Text-To-Speech* for the messages you want read aloud.

`install.sh` is the only file you need. It's self-contained, safe to re-run, and if you
start it inside a distrobox it moves itself to the host.

## What it sets up

```
SteamOS host                                   distrobox "tts" (archlinux:latest)
──────────────                                 ──────────────────────────────────
Mumble (Flatpak)                               python + venv
  │ speechd.sock                                 ~/.local/share/piper-tts/venv
speech-dispatcher (ships with SteamOS)                    │
  │ module "piper" (sd_generic)                           │
~/.local/bin/piper-say ── distrobox enter ──────►  piper -m voice.onnx -s 10 -f out.wav
  │
paplay out.wav
```

1. Creates the `tts` distrobox if it's missing, installs `python`, and installs `piper-tts` into a venv.
   SteamOS has no pip and its `/usr` is read-only, which is why Piper lives in the box.
2. Downloads the `en_US-libritts_r-medium` voice (~78 MB) to `~/piper-voices/` from
   [rhasspy/piper-voices](https://huggingface.co/rhasspy/piper-voices) and checks its SHA-256.
3. Writes `~/.local/bin/piper-say`, a host command that runs Piper in the box and plays the result.
4. Writes `~/.config/speech-dispatcher/speechd.conf` and `modules/piper-generic.conf`, which
   add the `piper` module and make it the default. Existing files are saved as `*.bak`. SteamOS's `/etc` isn't touched.
5. Installs the Mumble Flatpak if it's missing.
6. **Autostart at login (no `.bashrc` needed):** enables `~/.config/systemd/user/piper-tts-box.service`,
   which runs `podman start tts` when you log in, and makes sure `speech-dispatcher.socket` is enabled
   (speech-dispatcher then starts automatically when Mumble connects).
7. Restarts speech-dispatcher through systemd and speaks a test sentence.

Running Piper inside the box keeps it isolated from SteamOS: a SteamOS Python update can't break it.
If an Arch update in the box ever breaks the venv, re-run `install.sh` and it rebuilds it.

## Customising

- **Speaker:** the LibriTTS model has many speakers. Try one with `PIPER_SPEAKER=42 piper-say "test"`,
  then make it permanent with `PIPER_SPEAKER=42 bash install.sh`.
- **First syllable clipped?** `piper-say` adds 100 ms of silence before speech, because some audio devices
  drop the start of a new stream. Try a longer lead with `PIPER_LEAD_MS=200 piper-say "test"`,
  then make it permanent with `PIPER_LEAD_MS=200 bash install.sh`.
- Other settings: `PIPER_BOX` (container name, default `tts`) and `PIPER_BOX_IMAGE`.

## Gotchas

- **Never `pkill speech-dispatcher`.** The next `spd-say` would start a temporary copy that takes over
  the systemd socket and exits when idle. `spd-say` keeps working because it can start its own copy, but
  Flatpak Mumble can't, so its TTS goes silent. Restart it like this instead:
  ```bash
  systemctl --user restart speech-dispatcher.socket speech-dispatcher.service
  ```
- Mumble only connects to speech-dispatcher at startup. Restart Mumble after restarting speech-dispatcher.
- Quick checks: `piper-say "hello"`, `spd-say "hello"`, `spd-say -O` (engines), `spd-say -o piper -L` (voices).

## Use at your own risk

`install.sh` creates a distrobox container, installs packages inside it, and writes to
`~/.config/speech-dispatcher/` (existing files are saved as `*.bak`) and `~/.config/systemd/user/`.
Read the script before running it. It was written and tested on a Steam Deck running SteamOS.

## Credits and licences

- This repository's scripts are under the [MIT licence](LICENSE).
- [Piper](https://github.com/OHF-Voice/piper1-gpl) is GPL-licensed. It is installed from PyPI at install
  time and isn't included in this repository.
- The `en_US-libritts_r-medium` voice comes from [rhasspy/piper-voices](https://huggingface.co/rhasspy/piper-voices)
  and is trained on [LibriTTS-R](https://www.openslr.org/141/) (CC BY 4.0). It is downloaded at install time.

## Resources
https://piperhub.org/
