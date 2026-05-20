import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

class ChatServices {
  static const String _baseUrl = "https://api.deepseek.com/chat/completions";
  static const String _apiKey = "sk-077f361c63c1403abee999e9b8966197";

  Future<String> askDeepSeek(List<Map<String, dynamic>> chatHistory) async {
    try {
      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          "model": "deepseek-chat",
          "messages": chatHistory,
        }),
      );

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(utf8.decode(response.bodyBytes));
        return jsonData['choices'][0]['message']['content'];
      } else {
        debugPrint("API Error: ${response.statusCode} - ${response.body}");
        return "Maaf, terjadi kesalahan saat menghubungi server.";
      }
    } catch (e) {
      debugPrint("Network Error: $e");
      return "Maaf, periksa koneksi internet Anda.";
    }
  }
}
