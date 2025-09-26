import 'dart:convert';
import 'package:http/http.dart' as http;

class OpenAIService {
  final String apiKey = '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'; // replace with your key

  Future<String> sendMessage(List<Map<String, String>> messages) async {
    const url = 'https://api.openai.com/v1/chat/completions';

    final response = await http.post(
      Uri.parse(url),
      headers: {
        'Authorization': 'Bearer $apiKey',
        'Content-Type': 'application/json',
      },
      body: json.encode({
        'model': 'gpt-3.5-turbo',
        'messages': messages,
      }),
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return data['choices'][0]['message']['content'];
    } else {
      print('Error: ${response.body}');
      return 'Kuch ghalat hogaya. Dubara koshish karein.';
    }
  }
}
