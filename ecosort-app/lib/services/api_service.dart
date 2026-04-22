import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:mime/mime.dart';

import '../models/classification_result.dart';

class ApiService {
  // Update this URL based on your test device/emulator.
  // Android emulator: http://10.0.2.2:5000
  // iOS simulator: http://localhost:5000
  static const String baseUrl = 'http://10.0.2.2:5000';

  static Future<ClassificationResult> classifyImage(File imageFile) async {
    final uri = Uri.parse('$baseUrl/classify');
    final request = http.MultipartRequest('POST', uri);

    final mimeType = lookupMimeType(imageFile.path) ?? 'image/jpeg';
    final mimeParts = mimeType.split('/');

    request.files.add(
      await http.MultipartFile.fromPath(
        'image',
        imageFile.path,
        contentType: MediaType(mimeParts[0], mimeParts[1]),
      ),
    );

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    final body = jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode == 200) {
      return ClassificationResult.fromJson(body);
    }

    final message = body['error'] as String? ?? 'Something went wrong.';
    throw Exception(message);
  }
}
