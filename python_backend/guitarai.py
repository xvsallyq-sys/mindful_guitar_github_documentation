import os
import json
import modal

GROQ_BASE_URL = "PERSONAL GROQ URL HERE"  
# 1. Cloud environment setup
app = modal.App("guitar-audio-extractor")

pipeline_image = (
    modal.Image.debian_slim(python_version="3.10")
    .apt_install("ffmpeg")
    .pip_install("basic-pitch[tf]", "pretty_midi", "numpy<2", "openai")
)

# 2. Cloud function
@app.function(image=pipeline_image, gpu="T4", timeout=600)
def process_audio_in_cloud(input_audio_bytes: bytes, api_key: str) -> dict:
    import subprocess
    import pretty_midi
    import json
    from collections import Counter
    from basic_pitch.inference import predict
    from openai import OpenAI

    # Save incoming bytes
    with open("input_song.mp3", "wb") as f:
        f.write(input_audio_bytes)

    # Extract embedded song title/artist metadata from the MP3 if present
    song_metadata_title = "Unknown Track"
    try:
        probe = subprocess.run(
            ["ffprobe", "-v", "quiet", "-print_format", "json", "-show_format", "input_song.mp3"],
            capture_output=True, text=True, check=True
        )
        tags = json.loads(probe.stdout).get("format", {}).get("tags", {})
        title_tag = tags.get("title") or tags.get("TIT2") or ""
        artist_tag = tags.get("artist") or tags.get("TPE1") or ""
        if title_tag:
            song_metadata_title = f"{artist_tag} - {title_tag}".strip(" -")
    except Exception:
        pass

    # Step A: Standardize MP3
    print(f"Standardizing MP3 ({song_metadata_title}) with ffmpeg...")
    subprocess.run([
        "ffmpeg", "-y", "-i", "input_song.mp3",
        "-vn", "-ab", "192k", "-ar", "44100", "-f", "mp3", "output_song.mp3"
    ], check=True)

    # Step B: Extract clean guitar-range MIDI notes on the T4 GPU
    print("Extracting clean guitar MIDI notes with Basic Pitch on GPU...")
    model_output, midi_data, note_events = predict(
        "output_song.mp3",
        onset_threshold=0.65,
        frame_threshold=0.50,
        minimum_note_length=120.0,
        minimum_frequency=82.4,
        maximum_frequency=659.3
    )
    midi_data.write("output_song.mid")

    # Filter for strong, clear guitar notes
    raw_notes = []
    pitch_counter = Counter()
    for instrument in midi_data.instruments:
        for note in instrument.notes:
            duration = round(float(note.end - note.start), 2)
            if 40 <= note.pitch <= 84 and duration >= 0.16 and note.velocity >= 60:
                pitch = int(note.pitch)
                note_name = pretty_midi.note_number_to_name(pitch)
                pitch_class = "".join(c for c in note_name if not c.isdigit())
                pitch_counter[pitch_class] += 1
                raw_notes.append({
                    "start_sec": round(float(note.start), 2),
                    "duration_sec": duration,
                    "midi_pitch": pitch,
                    "note_name": note_name
                })

    raw_notes.sort(key=lambda x: (x["start_sec"], x["midi_pitch"]))

    # Group simultaneous notes (within 0.12s) into chord slices for accurate AI analysis
    chord_slices = []
    for n in raw_notes:
        if not chord_slices or (n["start_sec"] - chord_slices[-1]["start_sec"] > 0.12):
            chord_slices.append({"start_sec": n["start_sec"], "notes": [n["note_name"]]})
        else:
            if n["note_name"] not in chord_slices[-1]["notes"]:
                chord_slices[-1]["notes"].append(n["note_name"])

    top_pitches = ", ".join(f"{p} ({c}x)" for p, c in pitch_counter.most_common(8))

    # Step C: Unbiased, Deterministic AI Music Theory Analysis
    print("Analyzing exact key signature, capo, and chords with Groq AI...")
    client = OpenAI(base_url=GROQ_BASE_URL, api_key=api_key)
    model_id = "openai/gpt-oss-120b"

    prompt = f"""
    You are a deterministic music theory and guitar transcription engine.
    Track Metadata Title: "{song_metadata_title}"
    Most Frequent Pitch Classes in Audio: {top_pitches}
    Opening Simultaneous Note Slices: {json.dumps(chord_slices[:35])}

    Rules:
    1. First, use the Most Frequent Pitch Classes to mathematically identify the exact concert scale/key signature. If the Track Metadata Title is a known song, cross-check your key and chord progression against the real-world guitar arrangement.
    2. Determine the optimal beginner Capo fret (integer from 0 to 7) that converts sharp/flat barre chords into easy open chords (G, C, D, Em, Am, E, A, Dm). Use 0 if the song already uses open chords.
    3. List ONLY the exact open chord shapes (relative to that capo) used in the song's main loop. Whether the song uses 2, 3, 4, or 5 chords, return that exact number of chords—never add extra filler chords.

    Return ONLY a raw JSON object with these exact keys (no markdown backticks):
    {{
      "music_theory_analysis": "Step-by-step deduction of concert key from pitch histogram, capo transposition math, and resulting open chord shapes.",
      "recommended_capo_fret": 0,
      "key_signature": "Detected Key",
      "chords": ["Chord1", "Chord2"]
    }}
    """

    capo_fret = 0
    chords_list = ["Em", "G", "C"]
    key_sig = "Unknown Key"

    try:
        response = client.chat.completions.create(
            model=model_id,
            temperature=0.0,
            seed=42,
            max_tokens=2048,
            messages=[
                {"role": "system", "content": "You are a deterministic music theory engine. Output raw JSON only."},
                {"role": "user", "content": prompt}
            ]
        )

        raw_text = response.choices[0].message.content.strip()
        start_idx = raw_text.find("{")
        end_idx = raw_text.rfind("}")
        clean_json_text = raw_text[start_idx:end_idx + 1] if (start_idx != -1 and end_idx != -1) else raw_text

        theory_data = json.loads(clean_json_text)
        raw_capo = str(theory_data.get("recommended_capo_fret", 0))
        digits = "".join(c for c in raw_capo if c.isdigit())
        capo_fret = int(digits) if digits else 0

        ai_chords = theory_data.get("chords", [])
        if isinstance(ai_chords, list) and len(ai_chords) > 0:
            chords_list = [str(c) for c in ai_chords]

        key_sig = str(theory_data.get("key_signature", key_sig))

        print(f"\n🧠 AI THEORY ANALYSIS:\n{theory_data.get('music_theory_analysis', 'None')}")
        print(f"🎸 Key: {key_sig} | Capo: Fret {capo_fret} | Chords: {chords_list}\n")

    except Exception as e:
        print(f"\n⚠️ AI theory lookup hiccup ({e}), using deterministic pitch fallback.")

    # Step D: Deterministic Python Fretboard Math
    open_strings = [(1, 64), (2, 59), (3, 55), (4, 50), (5, 45), (6, 40)]
    mapped_notes = []

    for n in raw_notes:
        pitch = n["midi_pitch"]
        best_s, best_f = None, None
        best_score = 999

        for s, open_p in open_strings:
            rel_fret = pitch - (open_p + capo_fret)
            if 0 <= rel_fret <= 12:
                score = rel_fret + (0 if rel_fret <= 5 else 6)
                if score < best_score:
                    best_score = score
                    best_s, best_f = s, rel_fret

        if best_s is None:
            for s, open_p in open_strings:
                fret = pitch - open_p
                if 0 <= fret <= 14:
                    best_s, best_f = s, fret
                    break

        if best_s is not None:
            if mapped_notes and mapped_notes[-1]["string"] == best_s and (n["start_sec"] - mapped_notes[-1]["start_sec"] < 0.14):
                continue

            mapped_notes.append({
                "start_sec": n["start_sec"],
                "duration_sec": n["duration_sec"],
                "note_name": n["note_name"],
                "string": best_s,
                "fret": best_f,
                "song_title": song_metadata_title,
                "recommended_capo": f"Capo on Fret {capo_fret}" if capo_fret > 0 else "No Capo",
                "recommended_chords": chords_list
            })

    final_flutter_array = json.dumps(mapped_notes[:120], indent=2)

    with open("output_song.mp3", "rb") as f:
        mp3_bytes = f.read()
    with open("output_song.mid", "rb") as f:
        midi_bytes = f.read()

    return {
        "mp3_bytes": mp3_bytes,
        "midi_bytes": midi_bytes,
        "notes": raw_notes,
        "lesson_plan": final_flutter_array
    }
if __name__ == "__main__":
    AI_API_KEY = os.getenv(
        "GROQ_API_KEY",
        "PERSONAL GROQ KEY"
    )

    # 1. CONNECT TO DOWNLOADS: Automatically find the newest .mp3 in ~/Downloads
    downloads_dir = os.path.expanduser("~/Downloads")
    mp3_candidates = [
        os.path.join(downloads_dir, f)
        for f in os.listdir(downloads_dir)
        if f.lower().endswith(".mp3") and f.lower() != "test_lesson.mp3"
    ]

    if not mp3_candidates:
        raise FileNotFoundError(f"No .mp3 songs found in {downloads_dir}")

    local_file_path = max(mp3_candidates, key=os.path.getmtime)
    print(f"🎵 Found newest song in Downloads: {os.path.basename(local_file_path)}")

    # 2. CONNECT TO ASSETS: Automatically locate the Flutter assets/ folder
    script_dir = os.path.dirname(os.path.abspath(__file__))
    if os.path.isdir(os.path.join(script_dir, "assets")):
        assets_dir = os.path.join(script_dir, "assets")
    else:
        project_root = os.path.dirname(script_dir)
        assets_dir = os.path.join(project_root, "assets")
    os.makedirs(assets_dir, exist_ok=True)

    # 3. Read the song and run Modal in the cloud
    with open(local_file_path, "rb") as f:
        local_bytes = f.read()

    print("Deploying full pipeline to Modal (Audio + AI)...")
    with modal.enable_output():
        with app.run():
            result = process_audio_in_cloud.remote(local_bytes, AI_API_KEY)

    # 4. AUTO-CLEAN: Delete old songs and old lesson_plan.json from assets/
    print(f"Cleaning old songs from {assets_dir}...")
    for filename in os.listdir(assets_dir):
        if filename.lower().endswith((".mp3", ".mid", ".json")):
            os.remove(os.path.join(assets_dir, filename))
            print(f"  - Removed old file: {filename}")

    # 5. AUTO-SAVE: Drop the new files straight into assets/
    mp3_path = os.path.join(assets_dir, "test_lesson.mp3")
    with open(mp3_path, "wb") as f:
        f.write(result["mp3_bytes"])

    lesson_path = os.path.join(assets_dir, "lesson_plan.json")
    with open(lesson_path, "w") as f:
        f.write(result["lesson_plan"])

    # Keep the raw debug notes tucked inside python_backend/
    notes_path = os.path.join(script_dir, "notes_for_gemini.json")
    with open(notes_path, "w") as f:
        json.dump(result["notes"], f, indent=2)

    print(f"\n🎸 BOOM! Old songs cleared and new lesson saved straight into {assets_dir}!")
    print("👉 Hit Hot Restart in Flutter to load the new song.")
