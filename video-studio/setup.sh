#!/usr/bin/env bash
# Video studio setup: installs the five video tools next to this repo.
#   bash video-studio/setup.sh            OpenMontage + Lemo-Opuscar + Earshot (fast, ~1 min)
#   bash video-studio/setup.sh lingo      also VideoLingo (heavy: CPU torch + local ASR, several GB)
#   bash video-studio/setup.sh check      show what is installed
# Remotion needs no install here: its skills live in .claude/skills/remotion-*,
# and OpenMontage ships its own Remotion composer (vendor/openmontage/remotion-composer).
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
V="$HERE/vendor"; mkdir -p "$V"
ok()  { printf '  \033[32m✓\033[0m %s\n' "$*"; }
bad() { printf '  \033[31m✗\033[0m %s\n' "$*"; }

clone() { # repo dir
  if [ -d "$V/$2/.git" ]; then git -C "$V/$2" pull -q --ff-only || true
  else git clone -q --depth 1 "https://github.com/$1.git" "$V/$2"; fi
}

check() {
  echo "Video studio:"
  command -v earshot >/dev/null && earshot --version >/dev/null 2>&1 && ok "Earshot (sound effects)  → earshot make \"...\"" || bad "Earshot"
  [ -f "$V/lemo-opuscar/AGENTS.md" ] && [ -d "$V/lemo-opuscar/node_modules" ] && ok "Lemo-Opuscar (film styles) → $V/lemo-opuscar" || bad "Lemo-Opuscar"
  [ -x "$V/openmontage/.venv/bin/python" ] && ok "OpenMontage (script/voice/edit) → $V/openmontage" || bad "OpenMontage"
  [ -d "$V/openmontage/remotion-composer/node_modules" ] && ok "Remotion (motion) → .claude/skills/remotion-* + openmontage/remotion-composer" || bad "Remotion composer"
  "$V/videolingo/.venv/bin/python" -c 'import torch, streamlit, qwen_asr' 2>/dev/null && ok "VideoLingo (subtitles/translation/dubbing) → $V/videolingo" || bad "VideoLingo (run: setup.sh lingo)"
  command -v ffmpeg >/dev/null && ok "ffmpeg $(ffmpeg -version | head -1 | awk '{print $3}')" || bad "ffmpeg"
}

[ "${1:-}" = check ] && { check; exit 0; }

echo "==> Earshot"
command -v earshot >/dev/null && earshot --version >/dev/null 2>&1 || \
  pip install -q "earshot[mcp] @ git+https://github.com/Leonxlnx/earshot"   # NOT 'pip install earshot': that PyPI name is another project

echo "==> Lemo-Opuscar"
clone lemomo-ai/lemo-opuscar lemo-opuscar
# The lemo-opuscar plugin looks for the library in ~/lemo-opuscar: point it here.
[ -e "$HOME/lemo-opuscar" ] || ln -s "$V/lemo-opuscar" "$HOME/lemo-opuscar"
LEMO_OPUSCAR_HOME="$V/lemo-opuscar" sh "$V/lemo-opuscar/plugin/skills/lemo-opuscar/scripts/setup.sh" deps | tail -3

echo "==> OpenMontage"
clone OpenMontageInc/OpenMontage openmontage
[ -x "$V/openmontage/.venv/bin/python" ] && [ -d "$V/openmontage/remotion-composer/node_modules" ] || (cd "$V/openmontage" && make setup >/dev/null)

# Cloud sessions can't download Remotion's Chrome (remotion.media is blocked): use the pre-installed headless shell.
HS=$(ls /opt/pw-browsers/chromium_headless_shell-*/chrome-headless-shell-linux64/chrome-headless-shell 2>/dev/null | head -1 || true)
RC="$V/openmontage/remotion-composer/remotion.config.ts"
if [ -n "$HS" ] && [ ! -f "$RC" ]; then
  printf "import {Config} from '@remotion/cli/config';\nConfig.setBrowserExecutable('%s');\n" "$HS" > "$RC"
fi

if [ "${1:-}" = lingo ]; then
  echo "==> VideoLingo (heavy)"
  clone Huanshere/VideoLingo videolingo
  # download.pytorch.org may be blocked; the same torch from PyPI makes the installer skip that step
  (cd "$V/videolingo" && { [ -d .venv ] || uv venv -q --seed --python 3.12 .venv; } \
     && .venv/bin/python -m pip install -q torch==2.8.0 torchaudio==2.8.0 torchvision==0.23.0 \
     && { python3.12 setup_env.py --torch-backend cpu --skip-demucs \
          || VIDEOLINGO_FFMPEG_DIR=/usr/bin .venv/bin/python installer.py --yes --torch-backend cpu --skip-demucs; })
  # if its own FFmpeg download was blocked, run VideoLingo with VIDEOLINGO_FFMPEG_DIR=/usr/bin
fi
check
