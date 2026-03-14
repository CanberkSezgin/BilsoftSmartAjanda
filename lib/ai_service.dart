import 'dart:convert';
import 'package:http/http.dart' as http;

class AiService {
  static const String _apiKey =
      'YOUR_GROQ_API_KEY_HERE';
  static const String _endpoint =
      'https://api.groq.com/openai/v1/chat/completions';

  Future<String> mesajGonder(String mesaj) async {
    try {
      final response = await http.post(
        Uri.parse(_endpoint),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          'model': 'llama-3.3-70b-versatile',
          'messages': [
            {'role': 'user', 'content': mesaj},
          ],
          'temperature': 0.7,
          'max_tokens': 1024,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['choices'][0]['message']['content'] as String;
      } else {
        // Detaylı hata mesajı
        final errorBody = response.body;
        print('Groq API Hata: ${response.statusCode} - $errorBody');
        try {
          final errorData = jsonDecode(errorBody);
          final errorMsg = errorData['error']?['message'] ?? 'Bilinmeyen hata';
          return 'API Hatası: $errorMsg';
        } catch (_) {
          return 'Hata: Sunucudan ${response.statusCode} yanıtı alındı.\n$errorBody';
        }
      }
    } catch (e) {
      return 'Bağlantı hatası: $e';
    }
  }
}
