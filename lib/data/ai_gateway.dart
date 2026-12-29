import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:http/http.dart' as http;

/// A request that takes longer than this is treated as failed.
const aiTimeout = Duration(seconds: 60);

const rules = 'You are BraveTalk, a fair university viva examiner and coach. Use simple language. '
    'Stay respectful: never insult or threaten. If the user mentions self-harm or real danger, '
    'stop the viva and kindly urge them to contact a trusted person or emergency services now. Reply with JSON only.';

class AiError implements Exception {
  AiError(this.message);
  final String message;
  @override
  String toString() => message;
}

/// The only way the logic layer talks to the language model.
abstract class AiGateway {
  /// [pdf] is an optional document the model should read.
  Future<Map<String, dynamic>> ask(String task, {Uint8List? pdf});
}

/// Firebase AI Logic (middleware): the Gemini key stays in Firebase, not in the app.
class FirebaseGateway implements AiGateway {
  FirebaseGateway(this.models);
  final List<String> models;

  @override
  Future<Map<String, dynamic>> ask(String task, {Uint8List? pdf}) async {
    final content = pdf == null ? Content.text(task) : Content.multi([TextPart(task), InlineDataPart('application/pdf', pdf)]);
    Object error = AiError('No model is available');
    for (final model in models) {
      try {
        final response = await FirebaseAI.googleAI()
            .generativeModel(model: model, systemInstruction: Content.system(rules), generationConfig: GenerationConfig(responseMimeType: 'application/json'))
            .generateContent([content])
            .timeout(aiTimeout);
        return jsonDecode(response.text ?? '') as Map<String, dynamic>;
      } catch (e) {
        error = e;
      }
    }
    throw AiError('$error');
  }
}

/// Direct Gemini API with the user's own key, used until Firebase is set up.
class GeminiGateway implements AiGateway {
  GeminiGateway(this.apiKey, {http.Client? client, this.wait = const Duration(milliseconds: 1500), this.timeout = aiTimeout}) : _client = client ?? http.Client();
  final String apiKey;
  final Duration wait, timeout;
  final http.Client _client;
  List<String> _models = [];

  static const _api = 'https://generativelanguage.googleapis.com/v1beta/';

  Map<String, String> get _headers => {'Content-Type': 'application/json', 'x-goog-api-key': apiKey};

  Future<void> _findModels() async {
    final res = await _client.get(Uri.parse('${_api}models?pageSize=200'), headers: _headers).timeout(timeout);
    final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    if (res.statusCode != 200) throw AiError(data['error']?['message'] ?? 'Request failed');
    final flash = RegExp(r'gemini-[\d.]+-flash');
    final skip = RegExp('image|tts|audio|live|preview|exp');
    final names = [
      for (final m in (data['models'] as List? ?? []))
        if ((m['supportedGenerationMethods'] as List? ?? []).contains('generateContent') &&
            flash.hasMatch(m['name']) &&
            !skip.hasMatch(m['name']))
          m['name'] as String
    ];
    if (names.isEmpty) throw AiError('No Gemini Flash model is available for this key');
    double version(String n) => double.tryParse(RegExp(r'gemini-(\d+(\.\d+)?)').firstMatch(n)?.group(1) ?? '') ?? 0;
    int lite(String n) => n.contains('lite') ? 1 : 0;
    names.sort((a, b) => lite(a) != lite(b) ? lite(b) - lite(a) : version(b).compareTo(version(a)));
    _models = names.take(4).toList();
  }

  /// A busy model is retried once, then the next model is tried.
  @override
  Future<Map<String, dynamic>> ask(String task, {Uint8List? pdf}) async {
    if (_models.isEmpty) await _findModels();
    final body = jsonEncode({
      'systemInstruction': {'parts': [{'text': rules}]},
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': task},
            if (pdf != null) {'inlineData': {'mimeType': 'application/pdf', 'data': base64Encode(pdf)}},
          ]
        }
      ],
      'generationConfig': {'responseMimeType': 'application/json'},
    });
    var error = 'Request failed';
    for (final model in List<String>.of(_models)) {
      for (var attempt = 1; attempt <= 2; attempt++) {
        final res = await _client.post(Uri.parse('$_api$model:generateContent'), headers: _headers, body: body).timeout(timeout);
        final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        if (res.statusCode == 200) {
          final parts = data['candidates'][0]['content']['parts'] as List;
          return jsonDecode(parts.map((p) => p['text'] ?? '').join()) as Map<String, dynamic>;
        }
        error = data['error']?['message'] ?? error;
        if (![404, 429, 500, 503].contains(res.statusCode)) throw AiError(error);
        if (res.statusCode == 404 || res.statusCode == 429) break;
        await Future<void>.delayed(wait * attempt);
      }
    }
    throw AiError(error);
  }
}
