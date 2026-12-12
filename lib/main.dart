import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/services.dart' show rootBundle;

void main() {
  runApp(const MindfulGuitarApp());
}

class MindfulGuitarApp extends StatelessWidget {
  const MindfulGuitarApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mindful Guitar',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF141414),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF30611B),
          surface: Color(0xFF141414),
        ),
      ),
      home: const MainNavigationShell(),
    );
  }
}

// =========================================================
// 🧭 MAIN NAVIGATION SHELL (Clean 2-Tab Layout)
// =========================================================
class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({super.key});

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const HomeScreen(),
    const ChordLibraryScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: const Color(0xFF121212),
        selectedItemColor: const Color(0xFF30611B),
        unselectedItemColor: Colors.grey[600],
        showUnselectedLabels: true,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.spa), label: 'Lesson'),
          BottomNavigationBarItem(
            icon: Icon(Icons.music_note),
            label: 'Chords',
          ),
        ],
      ),
    );
  }
}

// =========================================================
// 🏠 MODULE 1: HOME SCREEN
// =========================================================
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isLessonRevealed = false;
  bool _isPreviewPlaying = false;
  Map<String, dynamic>? _cachedLesson;

  final Map<String, String> _currentTrack = {
    'title': 'My Lesson',
    'duration': 'Full Track',
    'bpm': 'Synced Audio',
    'url': 'test_lesson.mp3',
  };

  void _openLessonSheet(BuildContext context, Map<String, String> track) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.72,
          maxChildSize: 0.90,
          minChildSize: 0.50,
          builder: (_, scrollController) {
            return Padding(
              padding: const EdgeInsets.all(24.0),
              child: FutureBuilder<Map<String, dynamic>>(
                future: _generateLessonWithAI(
                  track['title']!,
                  'Peaceful',
                  track['bpm']!,
                ),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const SizedBox(
                      height: 220,
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircularProgressIndicator(color: Color(0xFF30611B)),
                            SizedBox(height: 16),
                            Text(
                              'Preparing your guitar lesson...',
                              style: TextStyle(color: Colors.white70),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  if (snapshot.hasError || !snapshot.hasData) {
                    return SizedBox(
                      height: 160,
                      child: Center(
                        child: Text(
                          'Unable to load lesson: ${snapshot.error}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.redAccent),
                        ),
                      ),
                    );
                  }

                  final lesson = snapshot.data!;
                  final chords =
                      (lesson['chords'] as List<dynamic>?)?.join(' • ') ??
                      'N/A';
                  final capo = lesson['capo']?.toString() ?? 'No Capo';

                  final List<GuitarNote> notes =
                      (lesson['real_notes'] as List<dynamic>?)
                          ?.cast<GuitarNote>() ??
                      [];

                  return SingleChildScrollView(
                    controller: scrollController,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.auto_awesome,
                              color: Color(0xFF30611B),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                track['title']!,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Launch interactive fretboard button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF30611B),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(
                              Icons.play_circle_filled,
                              size: 24,
                            ),
                            label: const Text(
                              'OPEN INTERACTIVE FRETBOARD',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.1,
                              ),
                            ),
                            onPressed: () {
                              _audioPlayer.stop();
                              setState(() {
                                _isPreviewPlaying = false;
                              });

                              Navigator.pop(ctx);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => InteractivePlayerScreen(
                                    title: track['title']!,
                                    bpm: track['bpm']!,
                                    audioUrl: track['url']!,
                                    notes: notes,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 16),

                        Text(
                          'Chords: $chords',
                          style: const TextStyle(
                            color: Color(0xFF81C784),
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Capo: $capo',
                          style: const TextStyle(
                            color: Colors.amber,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        const Divider(color: Colors.grey, height: 24),

                        const Text(
                          '🎵 Strumming Pattern:',
                          style: TextStyle(
                            color: Colors.white70,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          lesson['strumming'] ?? '',
                          style: TextStyle(color: Colors.grey[300]),
                        ),
                        const SizedBox(height: 12),

                        const Text(
                          '🧘 Mindfulness Focus:',
                          style: TextStyle(
                            color: Colors.white70,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          lesson['mindfulness'] ?? '',
                          style: TextStyle(color: Colors.grey[300]),
                        ),
                        const SizedBox(height: 12),

                        const Text(
                          '📝 Exercise:',
                          style: TextStyle(
                            color: Colors.white70,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          lesson['exercise'] ?? '',
                          style: TextStyle(color: Colors.grey[300]),
                        ),
                        const SizedBox(height: 14),

                        const Text(
                          '🎸 Tablature / Sheet:',
                          style: TextStyle(
                            color: Colors.white70,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.white12),
                          ),
                          child: Text(
                            lesson['tab'] ?? '',
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              color: Color(0xFF81C784),
                              fontSize: 13,
                              letterSpacing: 1.2,
                              height: 1.4,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  String _buildRealAsciiTab(List<GuitarNote> slice) {
    final Map<int, StringBuffer> lines = {
      1: StringBuffer('e|-'),
      2: StringBuffer('B|-'),
      3: StringBuffer('G|-'),
      4: StringBuffer('D|-'),
      5: StringBuffer('A|-'),
      6: StringBuffer('E|-'),
    };

    for (final n in slice) {
      final String fretStr = n.fret.toString();
      final int padLen = fretStr.length;
      for (int s = 1; s <= 6; s++) {
        if (s == n.stringIndex) {
          lines[s]!.write('$fretStr--');
        } else {
          lines[s]!.write('${'-' * padLen}--');
        }
      }
    }

    for (int s = 1; s <= 6; s++) {
      lines[s]!.write('|');
    }

    return [
      lines[1]!.toString(),
      lines[2]!.toString(),
      lines[3]!.toString(),
      lines[4]!.toString(),
      lines[5]!.toString(),
      lines[6]!.toString(),
    ].join('\n');
  }

  // Deterministic music theory analysis from the extracted notes in lesson_plan.json
  Map<String, dynamic> _analyzeNotesLocally(
    List<GuitarNote> notes,
    String mood,
  ) {
    final Set<String> pitchClasses = {};
    int minPositiveFret = 99;

    for (final n in notes) {
      final cleanName = n.chord.replaceAll(RegExp(r'[0-9]'), '').trim();
      if (cleanName.isNotEmpty) {
        pitchClasses.add(cleanName);
      }
      if (n.fret > 0 && n.fret < minPositiveFret) {
        minPositiveFret = n.fret;
      }
    }

    final bool hasSharps = pitchClasses.any((p) => p.contains('#'));
    final String capo =
        (minPositiveFret >= 1 && minPositiveFret <= 4 && hasSharps)
        ? 'Capo on Fret $minPositiveFret'
        : 'No Capo';

    final List<String> chords = hasSharps
        ? ['F#m', 'A', 'E', 'Bm']
        : ['Em', 'G', 'C'];

    return {
      'capo': capo,
      'chords': chords,
      'strumming': 'Down - Down - Up - Up - Down - Up (steady breath rhythm)',
      'mindfulness':
          'Keep your shoulders relaxed and let each note ring clearly before shifting frets.',
      'exercise':
          'Practice the opening melody slowly at 0.5x speed on the interactive fretboard, then build up to 1.0x.',
      'tab': _buildRealAsciiTab(notes),
      'real_notes': notes,
    };
  }

  Future<Map<String, dynamic>> _generateLessonWithAI(
    String title,
    String mood,
    String bpm,
  ) async {
    if (_cachedLesson != null) {
      return _cachedLesson!;
    }

    // 1. Load the extracted notes from assets/lesson_plan.json
    final String jsonString = await rootBundle.loadString(
      'assets/lesson_plan.json',
    );
    final dynamic decoded = jsonDecode(jsonString);

    final List<dynamic> parsedList = decoded is List
        ? decoded
        : (decoded['mapped_notes'] as List<dynamic>? ?? []);

    final List<GuitarNote> realNotes = parsedList
        .map((n) => GuitarNote.fromJson(n as Map<String, dynamic>))
        .where((n) => n.duration >= 0.15)
        .toList();

    // Read the pre-verified capo & chords embedded by guitarai.py
    final Map<String, dynamic> firstNoteObj = parsedList.isNotEmpty
        ? (parsedList.first as Map<String, dynamic>)
        : {};
    final String? pythonCapo = firstNoteObj['recommended_capo']?.toString();
    final List<dynamic>? pythonChords =
        firstNoteObj['recommended_chords'] as List<dynamic>?;

    final String realTab = _buildRealAsciiTab(realNotes);
    final localFallback = _analyzeNotesLocally(realNotes, mood);
    if (pythonCapo != null && pythonCapo.isNotEmpty) {
      localFallback['capo'] = pythonCapo;
    }
    if (pythonChords != null && pythonChords.isNotEmpty) {
      localFallback['chords'] = pythonChords;
    }

    // Count the most frequent pitch classes across the whole song
    final Map<String, int> pitchCounts = {};
    for (final item in parsedList) {
      final rawNote = (item['note_name'] ?? '').toString();
      final pitchClass = rawNote.replaceAll(RegExp(r'[0-9]'), '').trim();
      if (pitchClass.isNotEmpty) {
        pitchCounts[pitchClass] = (pitchCounts[pitchClass] ?? 0) + 1;
      }
    }
    final sortedPitches = pitchCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topPitchesSummary = sortedPitches
        .map((e) => '${e.key}: ${e.value}x')
        .join(', ');

    final sampleNotesForPrompt = parsedList.take(30).toList();
    final prompt =
        '''
You are an expert guitar teacher and music theorist.
Analyze this song's extracted note frequency distribution across the whole track:
Most frequent notes: $topPitchesSummary
Pre-verified Capo: ${pythonCapo ?? "Calculate from notes"}
Pre-verified Chords: ${pythonChords != null ? jsonEncode(pythonChords) : "Calculate from notes"}

Opening note sequence:
${jsonEncode(sampleNotesForPrompt)}

Rules:
1. Determine the exact key signature from the most frequent notes above.
2. Output ONLY the chords actually used in the main loop (do NOT add extra filler chords).
3. Return ONLY a valid JSON object matching this exact schema (no markdown backticks):
{
  "music_theory_analysis": "Step-by-step key, scale degree, and capo calculation.",
  "capo": "State the exact Capo fret (or 'No Capo')",
  "chords": ["Chord1", "Chord2"],
  "strumming": "Down - Down - Up - Up - Down - Up",
  "mindfulness": "One concise sentence connecting breathing and hand relaxation to this song.",
  "exercise": "One concise, actionable practice drill for these specific chords."
}
''';

    try {
      final response = await http
          .post(
            Uri.parse('PERSONAL GROQ URL HERE'),
            headers: {
              'Authorization':
                  'Bearer ${const String.fromEnvironment('PERSONAL GROQ API KEY HERE')}',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'model': 'openai/gpt-oss-120b',
              'temperature': 0.0,
              'seed': 42,
              'max_tokens': 2048,
              'messages': [
                {
                  'role': 'system',
                  'content':
                      'You are a deterministic music theory engine. Output raw JSON only.',
                },
                {'role': 'user', 'content': prompt},
              ],
            }),
          )
          .timeout(const Duration(seconds: 12));

      if (response.statusCode == 200) {
        final Map<String, dynamic> body = jsonDecode(response.body);
        final String rawText = body['choices'][0]['message']['content']
            .toString()
            .trim();

        final int startIdx = rawText.indexOf('{');
        final int endIdx = rawText.lastIndexOf('}');
        final String cleanJson = (startIdx != -1 && endIdx != -1)
            ? rawText.substring(startIdx, endIdx + 1)
            : rawText;

        final lessonData = jsonDecode(cleanJson) as Map<String, dynamic>;
        if (pythonCapo != null && pythonCapo.isNotEmpty) {
          lessonData['capo'] = pythonCapo;
        }
        if (pythonChords != null && pythonChords.isNotEmpty) {
          lessonData['chords'] = pythonChords;
        }
        lessonData['tab'] = realTab;
        lessonData['real_notes'] = realNotes;
        _cachedLesson = lessonData;
        return lessonData;
      }
      return localFallback;
    } catch (_) {
      return localFallback;
    }
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: 20.0,
                vertical: 16.0,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF141414).withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFF30611B)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.music_note,
                          color: Color(0xFF30611B),
                          size: 16,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'MINDFUL GUITAR',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  RichText(
                    textAlign: TextAlign.center,
                    text: const TextSpan(
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Serif',
                      ),
                      children: [
                        TextSpan(
                          text: 'Master the fretboard, one riff at a ',
                          style: TextStyle(color: Colors.white),
                        ),
                        TextSpan(
                          text: 'time',
                          style: TextStyle(
                            color: Color(0xFF30611B),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 15),
                  Text(
                    'Open your lesson below and let the music guide your mindfulness journey.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.grey[400],
                      fontSize: 15,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF161616),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey[800]!),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Single Clickable Tab: "Let's learn a lesson today"
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              _isLessonRevealed = !_isLessonRevealed;
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: _isLessonRevealed
                                  ? const Color(0xFF30611B)
                                  : const Color(0xFF242424),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFF30611B),
                                width: 1.2,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.auto_awesome,
                                  color: Colors.white,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  "Let's learn a lesson today",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  _isLessonRevealed
                                      ? Icons.keyboard_arrow_up
                                      : Icons.keyboard_arrow_down,
                                  color: Colors.white70,
                                  size: 20,
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Shows "My Lesson" when clicked
                        if (_isLessonRevealed) ...[
                          const SizedBox(height: 16),
                          const Divider(color: Colors.grey),
                          const SizedBox(height: 6),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            onTap: () async {
                              final String assetPath = _currentTrack['url']!;
                              if (_isPreviewPlaying) {
                                await _audioPlayer.pause();
                                if (mounted) {
                                  setState(() {
                                    _isPreviewPlaying = false;
                                  });
                                }
                              } else {
                                await _audioPlayer.stop();
                                await _audioPlayer.play(AssetSource(assetPath));
                                if (mounted) {
                                  setState(() {
                                    _isPreviewPlaying = true;
                                  });
                                }
                              }
                            },
                            leading: Icon(
                              _isPreviewPlaying
                                  ? Icons.pause_circle_filled
                                  : Icons.play_circle_fill,
                              color: _isPreviewPlaying
                                  ? Colors.amber
                                  : const Color(0xFF30611B),
                              size: 28,
                            ),
                            title: Text(
                              _currentTrack['title']!,
                              style: TextStyle(
                                color: _isPreviewPlaying
                                    ? Colors.amber
                                    : Colors.white,
                                fontWeight: _isPreviewPlaying
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                fontSize: 14,
                              ),
                            ),
                            subtitle: Text(
                              '${_currentTrack['bpm']} • ${_currentTrack['duration']}',
                              style: TextStyle(
                                color: Colors.grey[500],
                                fontSize: 12,
                              ),
                            ),
                            trailing: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF30611B),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              icon: const Icon(Icons.auto_awesome, size: 16),
                              label: const Text(
                                'Lesson',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              onPressed: () {
                                _openLessonSheet(context, _currentTrack);
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// =========================================================
// 🎸 INTERACTIVE FRETBOARD CANVAS SCREEN
// =========================================================
class InteractivePlayerScreen extends StatefulWidget {
  final String title;
  final String bpm;
  final String audioUrl;
  final List<GuitarNote> notes;

  const InteractivePlayerScreen({
    super.key,
    required this.title,
    required this.bpm,
    required this.audioUrl,
    required this.notes,
  });

  @override
  State<InteractivePlayerScreen> createState() =>
      _InteractivePlayerScreenState();
}

class _InteractivePlayerScreenState extends State<InteractivePlayerScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  final AudioPlayer _backingPlayer = AudioPlayer();
  final Map<int, AudioPlayer> _stringPlayers = {
    1: AudioPlayer(),
    2: AudioPlayer(),
    3: AudioPlayer(),
    4: AudioPlayer(),
    5: AudioPlayer(),
    6: AudioPlayer(),
  };

  bool _isPlaying = false;
  bool _isMuted = false;
  double _currentSpeed = 1.0;
  double _totalLessonDuration = 30.0;
  final Set<GuitarNote> _playedNotes = {};
  double _lastTime = 0.0;

  @override
  void initState() {
    super.initState();
    if (widget.notes.isNotEmpty) {
      final maxEnd = widget.notes
          .map((n) => n.startTime + n.duration)
          .reduce((a, b) => a > b ? a : b);
      _totalLessonDuration = maxEnd + 4.0;
    }

    _animController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: (_totalLessonDuration * 1000).round()),
    );

    _initAudioSync();
  }

  Future<void> _initAudioSync() async {
    try {
      await _backingPlayer.setSource(AssetSource('test_lesson.mp3'));
    } catch (e) {
      debugPrint('Audio load notice: $e');
    }

    _animController.addListener(() {
      final currentTime = _animController.value * _totalLessonDuration;

      if (currentTime < _lastTime) {
        _playedNotes.clear();
        _backingPlayer.seek(Duration.zero);
      }
      _lastTime = currentTime;

      for (final note in widget.notes) {
        if (!_playedNotes.contains(note) && currentTime >= note.startTime) {
          _playedNotes.add(note);
          if (_isMuted) {
            _playGuitarNote(note.stringIndex, note.fret);
          }
        }
      }
    });

    _startPlayback();
  }

  void _playGuitarNote(int stringIndex, int fret) {
    final stringBaseMidi = {1: 64, 2: 59, 3: 55, 4: 50, 5: 45, 6: 40};
    final int baseMidi = stringBaseMidi[stringIndex] ?? 40;
    final int midi = baseMidi + fret;
    final notes = [
      'C',
      'Db',
      'D',
      'Eb',
      'E',
      'F',
      'Gb',
      'G',
      'Ab',
      'A',
      'Bb',
      'B',
    ];
    final int octave = (midi / 12).floor() - 1;
    final String noteName = notes[midi % 12];
    final String url =
        'https://gleitz.github.io/midi-js-soundfonts/FluidR3_GM/acoustic_guitar_nylon-mp3/$noteName$octave.mp3';
    _stringPlayers[stringIndex]?.play(UrlSource(url));
  }

  void _startPlayback() async {
    setState(() => _isPlaying = true);
    try {
      await _backingPlayer.resume();
    } catch (_) {}
    _animController.forward();
  }

  void _pausePlayback() async {
    setState(() => _isPlaying = false);
    try {
      await _backingPlayer.pause();
    } catch (_) {}
    _animController.stop();
  }

  void _setSpeed(double speed) async {
    setState(() {
      _currentSpeed = speed;
      _playedNotes.clear();
    });
    try {
      await _backingPlayer.setPlaybackRate(speed);
      await _backingPlayer.seek(Duration.zero);
    } catch (_) {}
    _animController.duration = Duration(
      milliseconds: (_totalLessonDuration * 1000 / speed).round(),
    );
    _animController.forward(from: 0.0);
    if (!_isPlaying) {
      try {
        await _backingPlayer.resume();
      } catch (_) {}
      setState(() => _isPlaying = true);
    }
  }

  @override
  void dispose() {
    _backingPlayer.dispose();
    _animController.dispose();
    for (var player in _stringPlayers.values) {
      player.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0C1929),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.title, style: const TextStyle(fontSize: 15)),
            const Text(
              'Interactive Fretboard',
              style: TextStyle(fontSize: 11, color: Colors.cyanAccent),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<double>(
            initialValue: _currentSpeed,
            onSelected: _setSpeed,
            icon: const Icon(Icons.speed, color: Colors.white70),
            color: const Color(0xFF1E293B),
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 0.5,
                child: Text(
                  'Slow (0.5x)',
                  style: TextStyle(color: Colors.white),
                ),
              ),
              const PopupMenuItem(
                value: 1.0,
                child: Text(
                  'Normal (1.0x)',
                  style: TextStyle(color: Colors.white),
                ),
              ),
              const PopupMenuItem(
                value: 1.5,
                child: Text(
                  'Fast (1.5x)',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
          IconButton(
            icon: Icon(_isMuted ? Icons.volume_off : Icons.volume_up),
            color: _isMuted ? Colors.redAccent : Colors.white70,
            onPressed: () {
              setState(() {
                _isMuted = !_isMuted;
                _backingPlayer.setVolume(_isMuted ? 0.0 : 1.0);
              });
            },
          ),
          IconButton(
            icon: Icon(
              _isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill,
            ),
            iconSize: 32,
            color: const Color(0xFF8BC34A),
            onPressed: () {
              if (_isPlaying) {
                _pausePlayback();
              } else {
                _startPlayback();
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.replay),
            onPressed: () async {
              _playedNotes.clear();
              try {
                await _backingPlayer.seek(Duration.zero);
              } catch (_) {}
              _animController.forward(from: 0.0);
              if (!_isPlaying) {
                try {
                  await _backingPlayer.resume();
                } catch (_) {}
                setState(() => _isPlaying = true);
              }
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white10,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'Play each note as the bar crosses the cyan line',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12.0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF132238),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.cyanAccent.withValues(alpha: 0.2),
                      ),
                    ),
                    child: AnimatedBuilder(
                      animation: _animController,
                      builder: (context, child) {
                        final currentTime =
                            _animController.value * _totalLessonDuration;
                        return CustomPaint(
                          painter: FretboardPainter(
                            notes: widget.notes,
                            currentTime: currentTime,
                          ),
                          size: Size.infinite,
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              color: const Color(0xFF0F172A),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      _buildFingerLegend(
                        '1',
                        const Color(0xFF8BC34A),
                        'High e',
                      ),
                      const SizedBox(width: 12),
                      _buildFingerLegend('2', const Color(0xFF29B6F6), 'B / G'),
                      const SizedBox(width: 12),
                      _buildFingerLegend('3', const Color(0xFFFFA726), 'Bass'),
                    ],
                  ),
                  AnimatedBuilder(
                    animation: _animController,
                    builder: (context, child) {
                      final currentTime =
                          _animController.value * _totalLessonDuration;
                      return Text(
                        '${currentTime.toStringAsFixed(1)}s / ${_totalLessonDuration.toStringAsFixed(0)}s',
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 12,
                          fontFamily: 'monospace',
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFingerLegend(String num, Color color, String name) {
    return Row(
      children: [
        Container(
          width: 18,
          height: 18,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: Text(
            num,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
        ),
        const SizedBox(width: 4),
        Text(name, style: const TextStyle(color: Colors.white60, fontSize: 11)),
      ],
    );
  }
}

// =========================================================
// 🎨 TIME-BASED INTERACTIVE FRETBOARD PAINTER
// =========================================================
class FretboardPainter extends CustomPainter {
  final List<GuitarNote> notes;
  final double currentTime;

  FretboardPainter({required this.notes, required this.currentTime});

  @override
  void paint(Canvas canvas, Size size) {
    final stringSpacing = size.height / 7;
    const pixelPerSecond = 75.0;

    final fretDividerPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.05)
      ..strokeWidth = 1.0;
    for (double x = 0; x < size.width; x += 100) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), fretDividerPaint);
    }

    final stringNames = [
      'e (1st)',
      'B (2nd)',
      'G (3rd)',
      'D (4th)',
      'A (5th)',
      'E (6th)',
    ];
    for (int i = 1; i <= 6; i++) {
      final y = i * stringSpacing;
      final gauge = (1.5 + (i * 0.45));
      final stringPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..strokeWidth = gauge;

      canvas.drawLine(Offset(0, y), Offset(size.width, y), stringPaint);

      final labelSpan = TextSpan(
        text: stringNames[i - 1],
        style: const TextStyle(
          color: Colors.white30,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      );
      final labelPainter = TextPainter(
        text: labelSpan,
        textDirection: TextDirection.ltr,
      )..layout();
      labelPainter.paint(canvas, Offset(8, y - 12));
    }

    final targetX = size.width * 0.25;
    final targetPaint = Paint()
      ..color = Colors.cyanAccent.withValues(alpha: 0.65)
      ..strokeWidth = 2.5;
    canvas.drawLine(
      Offset(targetX, 0),
      Offset(targetX, size.height),
      targetPaint,
    );

    for (final note in notes) {
      final y = note.stringIndex * stringSpacing;
      final xStart = targetX + (note.startTime - currentTime) * pixelPerSecond;
      final blockWidth = (note.duration * pixelPerSecond).clamp(36.0, 400.0);

      if (xStart + blockWidth > 0 && xStart < size.width) {
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(xStart, y - 15, blockWidth, 30),
          const Radius.circular(15),
        );

        final blockPaint = Paint()..color = note.color;
        canvas.drawRRect(rect, blockPaint);

        final borderPaint = Paint()
          ..color = Colors.white.withValues(alpha: 0.4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5;
        canvas.drawRRect(rect, borderPaint);

        final textSpan = TextSpan(
          text: '${note.fret}',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        );
        final textPainter = TextPainter(
          text: textSpan,
          textDirection: TextDirection.ltr,
        )..layout();

        textPainter.paint(
          canvas,
          Offset(xStart + 12, y - textPainter.height / 2),
        );

        if (note.chord.isNotEmpty) {
          final chordSpan = TextSpan(
            text: note.chord,
            style: const TextStyle(
              color: Colors.white70,
              fontWeight: FontWeight.bold,
              fontSize: 12,
              letterSpacing: 1.1,
            ),
          );
          final chordPainter = TextPainter(
            text: chordSpan,
            textDirection: TextDirection.ltr,
          )..layout();

          chordPainter.paint(canvas, Offset(xStart + 12, y - 28));
        }
      }
    }

    final bounce = (1.0 - (currentTime * 4 % 1.0)).abs();
    final ballY = (stringSpacing * 3.5) - (bounce * 12.0);
    final ballPaint = Paint()..color = Colors.white;
    final ballGlow = Paint()
      ..color = Colors.cyanAccent.withValues(alpha: 0.5)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    canvas.drawCircle(Offset(targetX, ballY), 10, ballGlow);
    canvas.drawCircle(Offset(targetX, ballY), 7, ballPaint);
  }

  @override
  bool shouldRepaint(covariant FretboardPainter oldDelegate) => true;
}

// =========================================================
// 🎸 MODULE 2: CHORD LIBRARY & CHORD DIAGRAM PAINTER
// =========================================================
class ChordLibraryScreen extends StatefulWidget {
  const ChordLibraryScreen({super.key});

  @override
  State<ChordLibraryScreen> createState() => _ChordLibraryScreenState();
}

class _ChordLibraryScreenState extends State<ChordLibraryScreen> {
  String _selectedChord = 'Em';

  final Map<String, List<Map<String, int>>> _chordPlacements = {
    'A': [
      {'string': 4, 'fret': 2},
      {'string': 3, 'fret': 2},
      {'string': 2, 'fret': 2},
    ],
    'Am': [
      {'string': 2, 'fret': 1},
      {'string': 3, 'fret': 2},
      {'string': 4, 'fret': 2},
    ],
    'B': [
      {'string': 5, 'fret': 2},
      {'string': 4, 'fret': 2},
      {'string': 3, 'fret': 2},
      {'string': 2, 'fret': 2},
      {'string': 1, 'fret': 2},
      {'string': 4, 'fret': 4},
      {'string': 3, 'fret': 4},
      {'string': 2, 'fret': 4},
    ],
    'Bm': [
      {'string': 5, 'fret': 2},
      {'string': 4, 'fret': 2},
      {'string': 3, 'fret': 2},
      {'string': 2, 'fret': 2},
      {'string': 1, 'fret': 2},
      {'string': 2, 'fret': 3},
      {'string': 4, 'fret': 4},
      {'string': 3, 'fret': 4},
    ],
    'C': [
      {'string': 2, 'fret': 1},
      {'string': 4, 'fret': 2},
      {'string': 5, 'fret': 3},
    ],
    'D': [
      {'string': 3, 'fret': 2},
      {'string': 1, 'fret': 2},
      {'string': 2, 'fret': 3},
    ],
    'Dm': [
      {'string': 3, 'fret': 2},
      {'string': 1, 'fret': 1},
      {'string': 2, 'fret': 3},
    ],
    'Em': [
      {'string': 5, 'fret': 2},
      {'string': 4, 'fret': 2},
    ],
    'E': [
      {'string': 3, 'fret': 1},
      {'string': 4, 'fret': 2},
      {'string': 5, 'fret': 2},
    ],
    'F': [
      {'string': 1, 'fret': 1},
      {'string': 2, 'fret': 1},
      {'string': 3, 'fret': 1},
      {'string': 4, 'fret': 1},
      {'string': 5, 'fret': 1},
      {'string': 6, 'fret': 1},
      {'string': 3, 'fret': 2},
      {'string': 5, 'fret': 3},
      {'string': 4, 'fret': 3},
    ],
    'F#m': [
      {'string': 1, 'fret': 2},
      {'string': 2, 'fret': 2},
      {'string': 3, 'fret': 2},
      {'string': 4, 'fret': 2},
      {'string': 5, 'fret': 2},
      {'string': 6, 'fret': 2},
      {'string': 4, 'fret': 4},
      {'string': 5, 'fret': 4},
    ],
    'G': [
      {'string': 5, 'fret': 2},
      {'string': 6, 'fret': 3},
      {'string': 1, 'fret': 3},
    ],
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Interactive Chord Visualizer',
          style: TextStyle(fontSize: 16),
        ),
        backgroundColor: const Color(0xFF121212),
        centerTitle: true,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: _chordPlacements.keys.map((chord) {
                  final isSelected = _selectedChord == chord;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4.0),
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isSelected
                            ? const Color(0xFF30611B)
                            : const Color(0xFF242424),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => setState(() => _selectedChord = chord),
                      child: Text(chord),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 30),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1C1C1C),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey[800]!),
              ),
              child: CustomPaint(
                size: const Size(220, 280),
                painter: ChordDiagramPainter(
                  dots: _chordPlacements[_selectedChord] ?? const [],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =========================================================
// 🎼 STATIC CHORD DIAGRAM PAINTER
// =========================================================
class ChordDiagramPainter extends CustomPainter {
  final List<Map<String, int>> dots;

  ChordDiagramPainter({required this.dots});

  @override
  void paint(Canvas canvas, Size size) {
    const frets = 5;
    const strings = 6;
    final fretHeight = size.height / frets;
    final stringSpacing = size.width / (strings - 1);

    final linePaint = Paint()
      ..color = Colors.white54
      ..strokeWidth = 2.0;

    for (int i = 0; i <= frets; i++) {
      final y = i * fretHeight;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }

    for (int i = 0; i < strings; i++) {
      final x = i * stringSpacing;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), linePaint);
    }

    final dotPaint = Paint()..color = const Color(0xFF81C784);
    for (final dot in dots) {
      final stringIndex = dot['string']!;
      final fretIndex = dot['fret']!;

      final x = (6 - stringIndex) * stringSpacing;
      final y = (fretIndex - 0.5) * fretHeight;

      canvas.drawCircle(Offset(x, y), 9, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant ChordDiagramPainter oldDelegate) =>
      oldDelegate.dots != dots;
}

// =========================================================
// 🎵 NOTE DATA MODEL
// =========================================================
class GuitarNote {
  final int stringIndex;
  final int fret;
  final double startTime;
  final double duration;
  final Color color;
  final int finger;
  final String chord;

  GuitarNote({
    required this.stringIndex,
    required this.fret,
    required this.startTime,
    required this.duration,
    required this.color,
    required this.finger,
    this.chord = '',
  });

  factory GuitarNote.fromJson(Map<String, dynamic> json) {
    Color getStringColor(int s) {
      switch (s) {
        case 1:
          return const Color(0xFF8BC34A); // Green
        case 2:
          return const Color(0xFF29B6F6); // Blue
        case 3:
          return const Color(0xFFAB47BC); // Purple
        case 4:
          return const Color(0xFFFFA726); // Orange
        case 5:
          return const Color(0xFFEF5350); // Red
        default:
          return const Color(0xFF26C6DA); // Cyan
      }
    }

    final int s = (json['string'] as num?)?.toInt() ?? 6;
    return GuitarNote(
      stringIndex: s.clamp(1, 6),
      fret: (json['fret'] as num?)?.toInt() ?? 0,
      startTime:
          (json['start_sec'] as num? ?? json['startTime'] as num?)
              ?.toDouble() ??
          0.0,
      duration:
          (json['duration_sec'] as num? ?? json['duration'] as num?)
              ?.toDouble() ??
          0.5,
      color: getStringColor(s),
      finger: 1,
      chord: json['note_name']?.toString() ?? json['chord']?.toString() ?? '',
    );
  }
}
