import 'package:chatscreeh/chat_services.dart';
import 'package:flutter/material.dart';
import 'package:dash_chat_2/dash_chat_2.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  // Pengaturan User
  final ChatUser user = ChatUser(id: '1', firstName: 'User');
  final ChatUser userDS = ChatUser(
    id: '2',
    firstName: 'Dr. Robo',
    profileImage: 'assets/doctor.png',
  );

  // State Data
  List<ChatMessage> messages = [];
  List<Map<String, dynamic>> chatHistory = [];
  bool isTyping = false;
  bool isTtsEnabled = true;

  // Controllers & Services
  final ChatServices _chatServices = ChatServices();
  final FlutterTts flutterTts = FlutterTts();
  final TextEditingController _controller = TextEditingController();
  final SpeechToText _speechToText = SpeechToText();

  String _lastWords = '';

  @override
  void initState() {
    super.initState();
    _initTTS();
    _initSpeech();
  }

  /// Inisialisasi Suara AI (Bahasa Indonesia)
  Future<void> _initTTS() async {
    await flutterTts.setLanguage("id-ID");
    await flutterTts.setSpeechRate(0.5);
    await flutterTts.setPitch(1.0);
  }

  /// Inisialisasi Mic (Speech to Text)
  void _initSpeech() async {
    await _speechToText.initialize(
      onStatus: (status) {
        // Otomatis refresh UI saat mic berhenti (untuk warna ikon)
        if (status == 'notListening' || status == 'done') {
          setState(() {});
        }
      },
    );
    setState(() {});
  }

  /// Mulai Mendengarkan Suara (Bahasa Indonesia)
  void _startListening() async {
    await _speechToText.listen(
      onResult: _onSpeechResult,
      localeId: "id-ID",
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 3), // Berhenti otomatis jika diam 3 detik
    );
    setState(() {});
  }

  void _stopListening() async {
    await _speechToText.stop();
    setState(() {});
  }

  /// Teks suara langsung masuk ke input field dan terkirim otomatis jika final
  void _onSpeechResult(SpeechRecognitionResult result) {
    setState(() {
      _lastWords = result.recognizedWords;
      _controller.text = _lastWords;
    });

    // Jika sistem sudah yakin dengan kata-katanya (final), langsung kirim
    if (result.finalResult && _lastWords.trim().isNotEmpty) {
      askDeepSeek(_lastWords);
      _controller.clear();
      _stopListening();
    }
  }

  /// Fungsi Kirim Pesan ke DeepSeek
  void askDeepSeek(String inputText) async {
    if (inputText.trim().isEmpty) return;

    // Tambahkan instruksi sistem Medical Advisor (Hanya di awal)
    if (chatHistory.isEmpty) {
      chatHistory.add({
        "role": "system",
        "content": "You are a cautious and friendly health assistant. "
            "Ask the user questions to gather details about their symptoms step by step. Never diagnose. "
            "Just collect details like: what symptom, duration, severity, other symptoms, and red flag indicators. "
            "After 4–5 questions, give a general suggestion and remind the user to consult a doctor. Always include a disclaimer. "
            "Jawablah selalu dalam Bahasa Indonesia yang empati."
      });
    }

    final userMessage = ChatMessage(
      user: user,
      createdAt: DateTime.now(),
      text: inputText,
    );

    setState(() {
      messages.insert(0, userMessage);
      chatHistory.add({"role": "user", "content": inputText});
      isTyping = true;
    });

    try {
      final results = await _chatServices.askDeepSeek(chatHistory);

      if (mounted) {
        setState(() {
          isTyping = false;
          final aiMessage = ChatMessage(
            user: userDS,
            createdAt: DateTime.now(),
            text: results,
          );
          messages.insert(0, aiMessage);
          chatHistory.add({"role": "assistant", "content": results});
        });

        if (isTtsEnabled) {
          await flutterTts.speak(results);
        }
      }
    } catch (e) {
      debugPrint("Error in askDeepSeek: $e");
      if (mounted) setState(() => isTyping = false);
    }
  }

  /// UI Tampilan Awal (Welcome Screen)
  Widget _buildWelcomeScreen() {
    return Stack(
      children: [
        // Tombol Menu Samping (Kiri)
        Positioned(
          left: 10,
          top: MediaQuery.of(context).size.height * 0.35,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, spreadRadius: 1),
              ],
            ),
            child: IconButton(
              icon: const Icon(Icons.menu, color: Colors.black54),
              onPressed: () {},
            ),
          ),
        ),
        // Konten Utama
        Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 20),
                Lottie.network(
                  "https://assets10.lottiefiles.com/packages/lf20_m9zragkd.json",
                  width: 220,
                  height: 220,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) =>
                      Image.asset("assets/images/doctor.png", width: 180),
                ),
                const SizedBox(height: 20),
                Text(
                  'Hello Hamza!',
                  style: GoogleFonts.inter(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'What is the purpose of your visit today',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: Colors.black54,
                  ),
                ),
                const SizedBox(height: 25),
                // Baris 1 Suggestion
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    _buildSuggestionTile("Headache", Colors.red),
                    _buildSuggestionTile("Stomach Pain", Colors.green),
                  ],
                ),
                const SizedBox(height: 10),
                // Baris 2 Suggestion
                _buildSuggestionTile("Need a Checkup", Colors.deepPurple),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSuggestionTile(String text, Color color) {
    return InkWell(
      onTap: () => askDeepSeek(text),
      borderRadius: BorderRadius.circular(30),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: color.withOpacity(0.3), width: 1),
        ),
        child: Text(
          text,
          style: GoogleFonts.inter(
            color: color.withOpacity(0.7),
            fontWeight: FontWeight.w500,
            fontSize: 14,
          ),
        ),
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.only(left: 12.0),
          child: CircleAvatar(
            backgroundColor: Colors.white.withOpacity(0.2),
            child: ClipOval(
              child: Image.asset(
                "assets/images/doctor.png",
                width: 32,
                height: 32,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    const Icon(Icons.smart_toy, color: Colors.white, size: 20),
              ),
            ),
          ),
        ),
        title: Text("AI Doctor", style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            onPressed: () {
              setState(() => isTtsEnabled = !isTtsEnabled);
              if (!isTtsEnabled) flutterTts.stop();
            },
            icon: Icon(isTtsEnabled ? Icons.volume_up : Icons.volume_off),
          ),
        ],
      ),
      body: messages.isEmpty
          ? _buildWelcomeScreen()
      : DashChat(
        currentUser: user,
        onSend: (ChatMessage m) => askDeepSeek(m.text),
        messages: messages,
        typingUsers: isTyping ? [userDS] : [],
        messageOptions: MessageOptions(
          showTime: true,
          messageTextBuilder: (message, previousMessage, nextMessage) {
            bool isUserMessage = message.user.id == user.id;
            return Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
              decoration: BoxDecoration(
                color: isUserMessage ? Colors.deepOrangeAccent : Colors.grey[200],
                borderRadius: BorderRadius.circular(16),
              ),
              child: MarkdownBody(
                data: message.text,
                styleSheet: MarkdownStyleSheet(
                  p: GoogleFonts.inter(
                    fontSize: 16,
                    color: isUserMessage ? Colors.white : Colors.black87,
                  ),
                  strong: GoogleFonts.inter(
                    fontWeight: FontWeight.bold,
                    color: isUserMessage ? Colors.white : Colors.black87,
                  ),
                  listBullet: GoogleFonts.inter(
                    color: isUserMessage ? Colors.white : Colors.black87,
                  ),
                ),
              ),
            );
          },
        ),
        inputOptions: InputOptions(
          textController: _controller,
          alwaysShowSend: true,
          textInputAction: TextInputAction.send,
          inputMaxLines: 5,
          sendButtonBuilder: (send) => const SizedBox.shrink(),
          inputDecoration: InputDecoration(
            hintText: _speechToText.isListening ? "Listening..." : "Describe your symptoms...",
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(25),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0), width: 1),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(25),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0), width: 1),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(25),
              borderSide: BorderSide(color: Theme.of(context).primaryColor, width: 1.5),
            ),
            suffixIcon: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Icon(
                      _speechToText.isListening ? Icons.mic : Icons.mic_none,
                      color: _speechToText.isListening ? Colors.red : Theme.of(context).primaryColor,
                    ),
                    onPressed: () {
                      if (_speechToText.isNotListening) {
                        _startListening();
                      } else {
                        _stopListening();
                      }
                    },
                  ),
                  Container(
                    margin: const EdgeInsets.only(left: 4),
                    decoration: BoxDecoration(
                      color: Theme.of(context).primaryColor,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                      onPressed: () {
                        if (_controller.text.trim().isNotEmpty) {
                          askDeepSeek(_controller.text);
                          _controller.clear();
                          _stopListening();
                        }
                      },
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