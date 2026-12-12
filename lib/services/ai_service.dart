import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'hermes_evolution_service.dart';
import 'personality_service.dart';
import 'settings_service.dart';

class AiService {
  static final AiService instance = AiService._();
  AiService._();

  Future<String> chat({
    required String userMessage,
    List<Map<String, String>> history = const [],
    String? systemOverride,
    bool teluguPreferred = false,
  }) async {
    final settings = SettingsService.instance;
    final preset = SettingsService.providers.firstWhere(
      (p) => p.id == settings.providerId,
      orElse: () => SettingsService.providers.first,
    );
    if (preset.requiresKey && settings.apiKey.isEmpty) {
      return teluguPreferred || settings.isTelugu
          ? 'దయచేసి Settings లో మీ ${preset.name} API Key ను నమోదు చేయండి.'
          : 'Please add your ${preset.name} API Key in Settings first.';
    }

    final sysPrompt = systemOverride ?? _buildSystemPrompt(teluguPreferred);
    final messages = <Map<String, String>>[
      {'role': 'system', 'content': sysPrompt},
      ...history.take(12),
      {'role': 'user', 'content': userMessage},
    ];

    final uri = Uri.parse('${settings.baseUrl.replaceAll(RegExp(r'/+$'), '')}/chat/completions');
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (settings.apiKey.isNotEmpty) 'Authorization': 'Bearer ${settings.apiKey}',
    };
    final body = jsonEncode({
      'model': settings.model,
      'messages': messages,
      'temperature': 0.7,
      'max_tokens': 1024,
    });

    try {
      final resp = await http
          .post(uri, headers: headers, body: body)
          .timeout(const Duration(seconds: 35));
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final choices = data['choices'] as List?;
        if (choices != null && choices.isNotEmpty) {
          final msg = (choices.first as Map)['message'] as Map?;
          final content = (msg?['content'] ?? '').toString().trim();
          if (content.isNotEmpty) return content;
        }
      }
      debugPrint('[AiService] HTTP ${resp.statusCode}: ${resp.body}');
      return 'AI Error (${resp.statusCode}): ${_extractError(resp.body)}';
    } catch (e) {
      if (settings.providerId == 'ollama') {
        return teluguPreferred || settings.isTelugu
            ? 'Ollama సర్వర్ కనెక్ట్ కాలేదు. Termux లో `ollama serve` రన్ అవుతుందో లేదో చూడండి.'
            : "I can't reach the AI server. Is Ollama running in Termux?";
      }
      return 'Connection error: $e';
    }
  }

  Stream<String> streamChat({
    required String userMessage,
    List<Map<String, String>> history = const [],
    String? systemOverride,
    bool teluguPreferred = false,
  }) async* {
    final settings = SettingsService.instance;
    final preset = SettingsService.providers.firstWhere(
      (p) => p.id == settings.providerId,
      orElse: () => SettingsService.providers.first,
    );
    if (preset.requiresKey && settings.apiKey.isEmpty) {
      yield await chat(
        userMessage: userMessage,
        history: history,
        systemOverride: systemOverride,
        teluguPreferred: teluguPreferred,
      );
      return;
    }

    final sysPrompt = systemOverride ?? _buildSystemPrompt(teluguPreferred);
    final messages = <Map<String, String>>[
      {'role': 'system', 'content': sysPrompt},
      ...history.take(12),
      {'role': 'user', 'content': userMessage},
    ];

    final uri = Uri.parse('${settings.baseUrl.replaceAll(RegExp(r'/+$'), '')}/chat/completions');
    final client = http.Client();
    try {
      final req = http.Request('POST', uri)
        ..headers.addAll({
          'Content-Type': 'application/json',
          if (settings.apiKey.isNotEmpty) 'Authorization': 'Bearer ${settings.apiKey}',
        })
        ..body = jsonEncode({
          'model': settings.model,
          'messages': messages,
          'temperature': 0.7,
          'stream': true,
        });

      final streamed = await client.send(req).timeout(const Duration(seconds: 35));
      if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
        final full = await chat(
          userMessage: userMessage,
          history: history,
          systemOverride: systemOverride,
          teluguPreferred: teluguPreferred,
        );
        yield full;
        return;
      }

      var buffer = '';
      await for (final chunk in streamed.stream.transform(utf8.decoder)) {
        buffer += chunk;
        while (buffer.contains('\n')) {
          final idx = buffer.indexOf('\n');
          final line = buffer.substring(0, idx).trim();
          buffer = buffer.substring(idx + 1);
          if (!line.startsWith('data:')) continue;
          final payload = line.substring(5).trim();
          if (payload == '[DONE]') return;
          try {
            final json = jsonDecode(payload) as Map<String, dynamic>;
            final choices = json['choices'] as List?;
            if (choices != null && choices.isNotEmpty) {
              final delta = (choices.first as Map)['delta'] as Map?;
              final token = delta?['content']?.toString();
              if (token != null && token.isNotEmpty) {
                yield token;
              }
            }
          } catch (_) {}
        }
      }
    } catch (_) {
      yield await chat(
        userMessage: userMessage,
        history: history,
        systemOverride: systemOverride,
        teluguPreferred: teluguPreferred,
      );
    } finally {
      client.close();
    }
  }

  String _buildSystemPrompt(bool teluguPreferred) {
    final hermes = HermesEvolutionService.instance.buildHermesSystemContext();
    final persona = PersonalityService.instance.buildPersonaPrompt(teluguPreferred);
    return '$persona\n\n$hermes';
  }

  String _extractError(String raw) {
    try {
      final j = jsonDecode(raw);
      if (j is Map && j['error'] is Map) {
        return (j['error']['message'] ?? raw).toString();
      }
    } catch (_) {}
    return raw.length > 140 ? raw.substring(0, 140) : raw;
  }
}
