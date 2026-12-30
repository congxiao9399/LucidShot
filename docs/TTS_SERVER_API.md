# Custom HTTP TTS Narration Server API Specification

LucidShot's Auto-Zoom Screen Recording studio works **100% offline** out of the box (MP4 export + system audio + microphone).  
Optionally, you can connect any self-hosted local or LAN HTTP TTS server to generate synchronized voiceover narration and UTF-8 `.srt` subtitles, mixed automatically with `-18 dB` background audio ducking via `ffmpeg`.

Default endpoint checked by LucidShot: `http://127.0.0.1:18785` (configurable in the recording preview sidebar).

---

## Endpoints

### 1. `GET /health`

Checks server availability.

**Response (`200 OK`)**

```json
{
  "status": "ok",
  "default_preset": "video_narrator",
  "provider_configured": true,
  "ffmpeg_ok": true
}
```

---

### 2. `GET /v1/presets`

Returns available voice presets displayed in the sidebar picker.

**Response (`200 OK`)**

```json
{
  "default_preset": "video_narrator",
  "presets": {
    "video_narrator": {
      "label": "Narrator",
      "model": "default",
      "voice_id": "narrator-01",
      "speed": 1.0,
      "postprocess": "broadcast"
    }
  }
}
```

---

### 3. `POST /v1/tts/batch`

Synthesizes multiple narration lines (each line becomes one subtitle cue) with inter-line pauses.

**Request**

```json
{
  "items": [
    { "id": "s01", "text": "Welcome to this demo.", "pause_after_ms": 320 },
    { "id": "s02", "text": "Auto-zoom smoothly follows every click.", "pause_after_ms": 320 }
  ],
  "preset": "video_narrator",
  "format": "mp3",
  "cache_mode": "static",
  "postprocess": "broadcast",
  "merge": true,
  "export_srt": true,
  "output_dir": "/optional/local/path/only/when/localhost"
}
```

> Note: When the endpoint is non-localhost (LAN/remote), LucidShot automatically sets `merge: false`, `export_srt: false`, and omits `output_dir`, then downloads each audio segment via `audio_url` and concatenates audio + generates `.srt` locally with `ffmpeg`.

**Response (`200 OK`)**

```json
{
  "total_items": 2,
  "cache_hits": 0,
  "generated_count": 2,
  "total_duration_ms": 4820,
  "merged_audio_path": null,
  "srt_path": null,
  "items": [
    {
      "id": "s01",
      "text": "Welcome to this demo.",
      "start_ms": 0,
      "end_ms": 1800,
      "duration_ms": 1800,
      "pause_after_ms": 320,
      "cache_hit": false,
      "cache_key": "abc123",
      "audio_path": "/server/cache/abc123.mp3",
      "audio_url": "/v1/audio/abc123.mp3"
    },
    {
      "id": "s02",
      "text": "Auto-zoom smoothly follows every click.",
      "start_ms": 2120,
      "end_ms": 4500,
      "duration_ms": 2380,
      "pause_after_ms": 320,
      "cache_hit": false,
      "cache_key": "def456",
      "audio_path": "/server/cache/def456.mp3",
      "audio_url": "/v1/audio/def456.mp3"
    }
  ]
}
```

---

### 4. `GET /v1/audio/{cache_key}.{format}`

Returns the raw audio bytes (`audio/mpeg` or `audio/wav`) for an individual synthesized segment when `merged_audio_path` is `null` or not locally readable.

---

### 5. `POST /v1/tts` (Single-Line Synthesis)

Optional single-line synthesis endpoint used by [`TTSNarrationClient.synthesize`](../Sources/LucidShotCore/TTSNarrationClient.swift).

---

## Requirements on Client Machine

To concatenate remote audio segments and mux narration + subtitles into MP4, install `ffmpeg`:

```bash
brew install ffmpeg
```
