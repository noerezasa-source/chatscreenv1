import 'package:chatscreeh/chat_services.dart';
import 'package:flutter/material.dart';
import 'package:dash_chat_2/dash_chat_2.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';

class CareerBot extends StatefulWidget {
  const CareerBot({super.key});

  @override
  State<CareerBot> createState() => _CareerBotState();
}

class _CareerBotState extends State<CareerBot> {
  // Pengaturan User
  final ChatUser user = ChatUser(id: '1', firstName: 'User');
  final ChatUser botAI = ChatUser(
    id: '2', 
    firstName: 'Career Coach', 
    profileImage: 'assets/chef_robot.png' // Kamu bisa ganti dengan icon karir nanti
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
  final Color primaryColor = const Color(0xFF2E7D32); // Hijau Professional untuk Karir

  @override
  void initState() {
    super.initState();
    _initTTS();
    _initSpeech();
  }

  Future<void> _initTTS() async {
    await flutterTts.setLanguage("id-ID");
    await flutterTts.setSpeechRate(0.5);
    await flutterTts.setPitch(1.0);
  }

  void _initSpeech() async {
    await _speechToText.initialize(
      onStatus: (status) {
        if (status == 'notListening' || status == 'done') {
          setState(() {});
        }
      },
    );
    setState(() {});
  }

  void _startListening() async {
    await _speechToText.listen(
      onResult: _onSpeechResult,
      localeId: "id-ID",
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 3),
    );
    setState(() {});
  }

  void _stopListening() async {
    await _speechToText.stop();
    setState(() {});
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    setState(() {
      _lastWords = result.recognizedWords;
      _controller.text = _lastWords;
      _controller.selection = TextSelection.fromPosition(
        TextPosition(offset: _controller.text.length),
      );
    });

    if (result.finalResult && _lastWords.trim().isNotEmpty) {
      askDeepSeek(_lastWords);
      _controller.clear();
      _stopListening();
    }
  }

  void askDeepSeek(String inputText) async {
    if (inputText.trim().isEmpty) return;
    String textToSend = inputText;
    _controller.clear();

    if (chatHistory.isEmpty) {
      chatHistory.add({
        "role": "system",
        "content": "Anda adalah AI Career Bot & Resume Maker yang profesional dan ramah. "
                   "Tugas Anda adalah: "
                   "1. Bantu pengguna merencanakan karier dan menyusun Resume (CV) yang menarik. "
                   "2. Tanyakan informasi secara bertahap (satu per satu): Identitas, Pendidikan, Pengalaman Kerja, dan Keahlian. Jangan tanya semuanya sekaligus. "
                   "3. Setelah semua data terkumpul, buatkan draft Resume yang sangat rapi dalam format Markdown. "
                   "4. Berikan tips wawancara atau saran karier jika ditanya. "
                   "5. Jawablah selalu dalam Bahasa Indonesia yang formal namun hangat."
      });
    }

    final userMessage = ChatMessage(
      user: user,
      createdAt: DateTime.now(),
      text: textToSend,
    );

    setState(() {
      messages.insert(0, userMessage);
      chatHistory.add({"role": "user", "content": textToSend});
      isTyping = true;
    });

    try {
      final results = await _chatServices.askDeepSeek(chatHistory);

      if (mounted) {
        setState(() {
          isTyping = false;
          final aiMessage = ChatMessage(
            user: botAI,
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
      if (mounted) setState(() => isTyping = false);
    }
  }

  Widget _buildWelcomeOrLoading(bool isProcessing) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            isProcessing
                ? Lottie.asset("assets/meal_planner.json", width: 280, height: 280) // Bisa ganti lottie karir
                : Image.asset("assets/chef_robot.png", width: 250),
            const SizedBox(height: 20),
            Text(
              isProcessing ? 'Menyusun masa depanmu...' : 'Halo Hamza!',
              style: GoogleFonts.inter(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isProcessing 
                  ? 'Tunggu sebentar, saya sedang menyiapkan saran karier terbaik.' 
                  : 'Bagaimana saya bisa membantu karier Anda hari ini?',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 14, color: Colors.black54),
            ),
            const SizedBox(height: 24),
            if (!isProcessing)
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  _buildSuggestionTile("Buat Resume Baru", Colors.blue),
                  _buildSuggestionTile("Tips Interview", Colors.orange),
                  _buildSuggestionTile("Cari Jalur Karier", Colors.green),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestionTile(String text, Color color) {
    return InkWell(
      onTap: () => askDeepSeek(text),
      borderRadius: BorderRadius.circular(30),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: color.withOpacity(0.5), width: 1),
        ),
        child: Text(
          text,
          style: GoogleFonts.inter(
            color: color.withOpacity(0.8),
            fontWeight: FontWeight.w500,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildInputBar() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: const BoxDecoration(
          color: Colors.transparent,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, -2),
              )
            ],
          ),
          child: Row(
            children: [
              const SizedBox(width: 15),
              Expanded(
                child: TextField(
                  controller: _controller,
                  maxLines: 1,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (value) => askDeepSeek(value),
                  decoration: const InputDecoration(
                    hintText: "Tulis di sini....",
                    border: InputBorder.none,
                  ),
                ),
              ),
              IconButton(
                icon: Icon(
                  _speechToText.isListening ? Icons.mic : Icons.mic_none,
                  color: _speechToText.isListening ? Colors.red : Colors.green,
                ),
                onPressed: () => _speechToText.isNotListening 
                    ? _startListening() 
                    : _stopListening(),
              ),
              IconButton(
                icon: Icon(Icons.send_rounded, color: primaryColor),
                onPressed: () => askDeepSeek(_controller.text),
              ),
              const SizedBox(width: 5),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isWelcome = messages.isEmpty;
    bool isFirstLoading = isTyping && messages.length == 1;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: primaryColor,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: CircleAvatar(
            backgroundColor: Colors.white.withOpacity(0.2),
            child: const Icon(Icons.work, color: Colors.white, size: 20),
          ),
        ),
        title: Text(
          "AI Career & Resume",
          style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: () => setState(() {
              messages.clear();
              chatHistory.clear();
              isTyping = false;
            }),
          ),
          IconButton(
            onPressed: () {
              setState(() => isTtsEnabled = !isTtsEnabled);
              if (!isTtsEnabled) flutterTts.stop();
            },
            icon: Icon(
              isTtsEnabled ? Icons.volume_up : Icons.volume_off,
              color: Colors.white,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: (isWelcome || isFirstLoading)
                ? _buildWelcomeOrLoading(isFirstLoading)
                : DashChat(
                    currentUser: user,
                    onSend: (ChatMessage m) => askDeepSeek(m.text),
                    messages: messages,
                    typingUsers: isTyping ? [botAI] : [],
                    messageOptions: MessageOptions(
                      currentUserContainerColor: primaryColor,
                      containerColor: Colors.white,
                      messageTextBuilder: (msg, p, n) {
                        bool isUser = msg.user.id == user.id;
                        return Container(
                          padding: const EdgeInsets.all(4),
                          child: MarkdownBody(
                            data: msg.text,
                            styleSheet: MarkdownStyleSheet(
                              p: TextStyle(color: isUser ? Colors.white : Colors.black87),
                              h1: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        );
                      },
                    ),
                    inputOptions: const InputOptions(inputDisabled: true),
            ),
          ),
          _buildInputBar(),
        ],
      ),
    );
  }
}
