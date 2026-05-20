import 'package:chatscreeh/chat_services.dart';
import 'package:flutter/material.dart';
import 'package:dash_chat_2/dash_chat_2.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';

class MealPlannerBot extends StatefulWidget {
  const MealPlannerBot({super.key});

  @override
  State<MealPlannerBot> createState() => _MealPlannerBotState();
}

class _MealPlannerBotState extends State<MealPlannerBot> {
  // Pengaturan User
  final ChatUser user = ChatUser(id: '1', firstName: 'User');
  final ChatUser botAI = ChatUser(
    id: '2', 
    firstName: 'Chef Robo', 
    profileImage: 'assets/chef_robot.png'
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
  final Color primaryColor = const Color(0xFF5C6BC0); // Indigo yang elegan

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
        "content": "Anda adalah perencana makan profesional dan ahli gizi. Buatlah rencana makan khusus berdasarkan preferensi pengguna. Jawab selalu dalam Bahasa Indonesia.",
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

  // Tampilan Welcome (Robot) atau Loading (Panci)
  Widget _buildWelcomeOrLoading(bool isProcessing) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            isProcessing
                ? Lottie.asset("assets/meal_planner.json", width: 280, height: 280)
                : Image.asset("assets/chef_robot.png", width: 250),
            const SizedBox(height: 20),
            Text(
              isProcessing ? 'Cooking your ideas...' : 'Hello Hamza!',
              style: GoogleFonts.inter(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isProcessing 
                  ? 'Wait a moment, I am preparing your plan' 
                  : 'What is the purpose of your visit today',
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
                  _buildSuggestionTile("Vegan Weekly Plan", Colors.orange),
                  _buildSuggestionTile("Dinner Ideas", Colors.green),
                  _buildSuggestionTile("High Protein Meals", Colors.purple),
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

  // Input Bar yang Selalu Muncul di Atas Area Navigasi (Safe Area)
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
                    hintText: "Write here....",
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
            child: Image.asset("assets/chef_robot.png"), // Robot di atas kiri
          ),
        ),
        title: Text(
          "AI Meal Planner",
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
                            ),
                          ),
                        );
                      },
                    ),
                    inputOptions: const InputOptions(inputDisabled: true),
            ),
          ),
          _buildInputBar(), // Dibungkus SafeArea di dalamnya
        ],
      ),
    );
  }
}
