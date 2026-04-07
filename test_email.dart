import 'dart:convert';
import 'package:http/http.dart' as http;

void main() async {
  final url = Uri.parse('https://api.emailjs.com/api/v1.0/email/send');
  final response = await http.post(
    url,
    headers: {'Content-Type': 'application/json'},
    body: json.encode({
      'service_id': 'service_n8glpi7',
      'template_id': 'template_sygx7uv',
      'user_id': 'E3Xis8T7P1Uwm2bJt',
      'template_params': {
        'email': 'markangelodumaguin13@gmail.com', // putting a valid email here just to test (from their screenshot)
        'username': 'Test',
        'otp': '123456',
      }
    }),
  );

  print('Status code: ${response.statusCode}');
  print('Body: ${response.body}');
}
