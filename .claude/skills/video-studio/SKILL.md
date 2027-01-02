---
name: video-studio
description: Make a professional video from an idea with five connected tools — OpenMontage (script, voice, edit), Lemo-Opuscar (film style), Remotion (motion graphics), Earshot (sound effects) and VideoLingo (subtitles, translation, dubbing). Use when the user asks for a video, reel, promo, explainer, motion graphic or film (فيديو، ريلز، إعلان، موشن، فيلم قصير، مونتاج), wants a sound effect for a video, or wants a video subtitled, translated or dubbed (ترجمة، دبلجة، سب تايتل).
---

# Video studio (استوديو الفيديو)

Idea → finished video. Five tools, each with one job:

| Step | Tool | Job | Where |
|---|---|---|---|
| 1 | **OpenMontage** | script, research, voiceover, music, montage, final render | `video-studio/vendor/openmontage` |
| 2 | **Lemo-Opuscar** | the film's visual style (99 code-made styles) | plugin `lemo-opuscar` · library `video-studio/vendor/lemo-opuscar` |
| 3 | **Remotion** | motion graphics, titles, captions, animation in React | skills `remotion-*` in `.claude/skills/` · composer `vendor/openmontage/remotion-composer` |
| 4 | **Earshot** | sound effects from words (whoosh, click, impact, ambience) | CLI `earshot` · MCP server `earshot` (plugin) |
| 5 | **VideoLingo** | subtitles, translation, dubbing into other languages | `video-studio/vendor/videolingo` |

## 0. Ready the tools

Run `bash video-studio/setup.sh check`. If anything shows ✗, run `bash video-studio/setup.sh` (about a minute;
add `lingo` only when the video needs translation or dubbing — that install is several GB).
Don't `pip install earshot`: that PyPI name is a different project; the setup script installs the right one.

## 1. Brief — one round of questions

Ask together, once: topic and goal, audience, language(s) and dialect (e.g. Saudi Arabic), length,
format (9:16 reel / 16:9 / 1:1), style preference (or offer 3 Lemo-Opuscar styles that fit), voice (narration or
not), and whether other language versions are wanted. Default when unanswered: 60 s, 9:16, Arabic narration.
Put each video in `video-studio/projects/<slug>/` and keep `BRIEF.md` there.

## 2. Build

- **Script, voice, edit — OpenMontage.** Work inside `video-studio/vendor/openmontage`: read its `AGENT_GUIDE.md`
  first and follow its pipeline (it routes the request, writes the script, makes the voiceover with Piper or a
  cloud TTS from `.env`, and assembles the cut). Write outputs to the project folder.
- **Style — Lemo-Opuscar.** Use the `lemo-opuscar` skill (plugin) to pick the style and direct the visuals. The library
  is already at `~/lemo-opuscar` (a link to `video-studio/vendor/lemo-opuscar`); read its `AGENTS.md` and the chosen
  style's `STYLE.md`. If the plugin isn't loaded, follow `video-studio/vendor/lemo-opuscar/plugin/skills/lemo-opuscar/SKILL.md`.
- **Motion — Remotion.** For titles, kinetic text, lower thirds, captions and transitions, load
  `remotion-best-practices` first, then the specific `remotion-*` skill (`remotion-captions`, `remotion-render`, …).
  Arabic text: RTL, a font with Arabic glyphs (e.g. Noto Kufi/Naskh Arabic, Cairo, Tajawal), and check every frame
  for broken joining.
- **Sound — Earshot.** One effect per cut or reveal, not more:
  `earshot make "soft whoosh transition" -o sfx/whoosh.wav`; list with `earshot sounds`; a whole set with
  `earshot make` + a spec. Mix under the voice (effects about −18 LUFS, voice about −14).
- **Languages — VideoLingo.** After the master is locked: from `vendor/videolingo`,
  `VIDEOLINGO_FFMPEG_DIR=/usr/bin .venv/bin/python start.py --api` (the env var only where its own FFmpeg is missing), then
  `POST /input {"source": "<abs path>"}`, `POST /run {"stage":"all","target_language":"en","dubbing":true}`,
  poll `GET /status` (details in its `docs/api.md`). It needs an OpenAI-compatible LLM key in `config.yaml`.

## 3. Check before delivering

Render stills at a few timestamps and look at them; check audio levels and that every word of Arabic is joined and
right-to-left; play the first 3 seconds as a hook. Then deliver the MP4 (and SRTs, other language versions) from
`video-studio/projects/<slug>/renders/` and say where they are.

## Keys

Cloud providers are optional; each tool's own `.env` / `config.yaml` holds them (OpenMontage `.env`,
VideoLingo `config.yaml`). Never write keys into this repository.
