import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class MindFoodApiException implements Exception {
  const MindFoodApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

class MindFoodApi {
  MindFoodApi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const String _configuredBase = String.fromEnvironment('API_BASE_URL');

  Uri _uri(String path) {
    if (_configuredBase.trim().isEmpty) {
      return Uri.base.resolve(path);
    }
    final baseText = _configuredBase.endsWith('/')
        ? _configuredBase
        : '$_configuredBase/';
    return Uri.parse(baseText).resolve(path);
  }

  Future<Map<String, dynamic>> classify(XFile image) async {
    final bytes = await image.readAsBytes();
    final request = http.MultipartRequest('POST', _uri('classify'))
      ..files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: image.name),
      );
    final streamed = await _client
        .send(request)
        .timeout(const Duration(seconds: 45));
    final response = await http.Response.fromStream(streamed)
        .timeout(const Duration(seconds: 15));
    return _decode(response);
  }

  Future<Map<String, dynamic>> health() async {
    final response = await _client
        .get(_uri('health'))
        .timeout(const Duration(seconds: 12));
    return _decode(response);
  }

  Future<Map<String, dynamic>> searchDelicacies(String search) async {
    final uri = _uri('delicacies').replace(
      queryParameters: search.trim().isEmpty ? null : {'search': search.trim()},
    );
    final response = await _client
        .get(uri)
        .timeout(const Duration(seconds: 12));
    return _decode(response);
  }

  Future<Map<String, dynamic>> getDelicacy(int id) async {
    final response = await _client
        .get(_uri('delicacies/$id'))
        .timeout(const Duration(seconds: 12));
    return _decode(response);
  }

  Map<String, dynamic> _decode(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) return decoded;
      throw const MindFoodApiException(
        'The server returned an unexpected response.',
      );
    } on FormatException {
      throw const MindFoodApiException(
        'The server response could not be read.',
      );
    }
  }

  void close() => _client.close();
}
