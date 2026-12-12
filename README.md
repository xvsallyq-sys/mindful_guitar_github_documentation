# Mindful Guitar


---


## The Problem


Learning to play a favorite song on guitar is still largely stuck between static tablature websites and rigid subscription apps, and there are several problems with this process:


* **Inaccurate, crowdsourced tabs:** Free tab sites rely on manual user transcriptions that frequently have the wrong key, missing notes, or inconsistent timing—leaving beginners unsure whether they are playing a song right.

* **Intimidating barre chords for beginners:** Many popular songs are recorded in keys full of sharp or flat chords (like B major or F#m). Most tools dump those barre chords straight onto beginners instead of calculating the optimal capo fret that converts the song into playable open chords.

* **Static text with zero rhythm feedback:** Reading flat ASCII tabs does not show *when* to strike a note or how long to let it ring. Beginners have to constantly pause, rewind, and guess the timing by ear.

* **Rigid song libraries and paywalls:** Existing interactive guitar apps lock learners into a small catalog of licensed tracks and charge monthly fees, offering no way to turn a song you already own into a guided lesson.

* **Rushed, stressful practice:** Most learning tools gamify speed and scores rather than encouraging relaxed hand posture, steady breathing, and slow, intentional repetition—causing beginners to tense up and burn out.


---


## Our Solution


**Mindful Guitar** is an open, end-to-end Flutter application and serverless GPU transcription pipeline that turns **any `.mp3` audio file** into a synchronized, beginner-friendly guitar lesson—automatically.


Simply drop a song into your `Downloads` folder and run the backend pipeline. The system spins up an **NVIDIA T4 GPU on Modal**, standardizes the audio with `ffmpeg`, extracts clean guitar-range polyphonic MIDI notes using Spotify's **Basic Pitch**, and runs a deterministic music theory engine (**Groq LLM** + custom Python fretboard math) to detect the exact concert key, calculate the easiest beginner **capo fret**, identify the real open **chord progression**, and map every note to its optimal `(string, fret)` position. The pipeline then auto-cleans the Flutter `assets/` directory and drops the finished lesson straight into the app.


Inside the **Flutter app**, learners get a calm, dark-mode practice workspace featuring:


* **Instant Lesson Breakdown:** Displays the detected open chords, recommended capo position, strumming pattern, a targeted practice drill, a mindfulness focus cue (connecting breath and hand relaxation to the song), and auto-generated 6-string ASCII tablature.

* **Real-Time Interactive Fretboard:** A custom-painted 6-string scrolling canvas synced to the track's audio, with color-coded note blocks crossing a cyan target playhead and a pulsing beat indicator.

* **Flexible Practice Controls:** Slow down tricky riffs to **0.5x**, play at **1.0x**, or challenge yourself at **1.5x**, with one-tap replay.

* **Mute-to-Synth Mode:** Mute the backing track at any time, and the app dynamically synthesizes each individual acoustic nylon guitar note (`FluidR3_GM` soundfonts) across 6 independent string channels so you can hear the exact melody in isolation.

* **Interactive Chord Library:** A built-in reference tab with a custom-drawn 6-string, 5-fret finger placement visualizer covering 12 essential open and barre chords (`A`, `Am`, `B`, `Bm`, `C`, `D`, `Dm`, `E`, `Em`, `F`, `F#m`, `G`).

* **Offline-First Fallback:** Even without a live Groq API key, the Flutter client reads pre-verified capo, chord, and note timing data straight from `assets/lesson_plan.json` so the fretboard and tablature always work.

<img width="1332" height="707" alt="image" src="https://github.com/user-attachments/assets/b8354996-4aeb-41f6-8401-f3d2bcffc338" />
<img width="1347" height="698" alt="image" src="https://github.com/user-attachments/assets/68fc74a6-2660-43ae-be32-59f295168da9" />
<img width="1342" height="700" alt="image" src="https://github.com/user-attachments/assets/64b45d89-9bca-45fe-80f1-39058ce54354" />
<img width="1343" height="697" alt="image" src="https://github.com/user-attachments/assets/89f3d898-73da-479b-b4ab-c051f79ace5e" />
<img width="1327" height="702" alt="image" src="https://github.com/user-attachments/assets/06c0b04d-2e8b-4316-a35a-5622bb5954e8" />
<img width="1340" height="701" alt="image" src="https://github.com/user-attachments/assets/a5a1a12d-2f6e-45a4-9de0-a95011404d5c" />
