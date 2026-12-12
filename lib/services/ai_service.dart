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

  bool _isGeminiEndpoint(String baseUrl, String providerId) {
    return providerId == 'gemini' ||
        baseUrl.toLowerCase().contains('generativelanguage.googleapis.com');
  }

  Uri _buildChatCompletionsUri(String rawBaseUrl, String providerId) {
    final clean = rawBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (clean.endsWith('/chat/completions')) {
      return Uri.parse(clean);
    }
    if (_isGeminiEndpoint(clean, providerId)) {
      if (clean.endsWith('/v1beta') || clean.endsWith('/v1')) {
        return Uri.parse('$clean/openai/chat/completions');
      }
      if (clean == 'https://generativelanguage.googleapis.com') {
        return Uri.parse('$clean/v1beta/openai/chat/completions');
      }
    }
    return Uri.parse('$clean/chat/completions');
  }

  Future<List<String>> fetchAvailableGeminiModels(String apiKey) async {
    if (apiKey.trim().isEmpty) return [];
    final uri = Uri.parse('https://generativelanguage.googleapis.com/v1beta/models');
    final resp = await http
        .get(uri, headers: {'X-goog-api-key': apiKey.trim()})
        .timeout(const Duration(seconds: 15));
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw Exception('HTTP ${resp.statusCode}: ${_extractError(resp.body)}');
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final rawModels = (data['models'] as List?) ?? [];
    final usable = <String>[];
    for (final m in rawModels) {
      if (m is! Map) continue;
      final name = (m['name'] ?? '').toString();
      final methods = (m['supportedGenerationMethods'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          [];
      if (!methods.contains('generateContent')) continue;
      final id = name.startsWith('models/') ? name.substring(7) : name;
      final lower = id.toLowerCase();
      if (!lower.contains('gemini')) continue;
      if (lower.contains('embedding') ||
          lower.contains('tts') ||
          lower.contains('imagen') ||
          lower.contains('veo')) {
        continue;
      }
      usable.add(id);
    }
    return usable;
  }

  String _pickBestGeminiModel(List<String> models) {
    final preferredOrder = [
      (String m) => m.contains('flash') && !m.contains('lite') && !m.contains('8b'),
      (String m) => m.contains('flash'),
      (String m) => m.contains('pro'),
      (String m) => true,
    ];
    for (final pred in preferredOrder) {
      final matches = models.where((m) => pred(m.toLowerCase())).toList();
      if (matches.isNotEmpty) {
        // Prefer latest numeric version (last or highest sorted lexicographically)
        matches.sort((a, b) => b.compareTo(a));
        return matches.first;
      }
    }
    return models.first;
  }

  Future<String?> _tryGeminiNativeGenerate({
    required String apiKey,
    required String model,
    required String systemPrompt,
    required List<Map<String, String>> conversation,
  }) async {
    final cleanModel = model.startsWith('models/') ? model.substring(7) : model;
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$cleanModel:generateContent',
    );
    final contents = conversation
        .where((m) => m['role'] != 'system')
        .map((m) => {
              'role': m['role'] == 'assistant' ? 'model' : 'user',
              'parts': [
                {'text': m['content'] ?? ''}
              ],
            })
        .toList();

    final resp = await http
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'X-goog-api-key': apiKey.trim(),
          },
          body: jsonEncode({
            'systemInstruction': {
              'parts': [
                {'text': systemPrompt}
              ],
            },
            'contents': contents,
            'generationConfig': {
              'temperature': 0.7,
              'maxOutputTokens': 1024,
            },
          }),
        )
        .timeout(const Duration(seconds: 35));

    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final candidates = data['candidates'] as List?;
      if (candidates != null && candidates.isNotEmpty) {
        final parts = ((candidates.first as Map)['content'] as Map?)?['parts'] as List?;
        final text = (parts ?? [])
            .map((p) => (p is Map ? (p['text'] ?? '') : '').toString())
            .join()
            .trim();
        if (text.isNotEmpty) return text;
      }
    }
    return null;
  }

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

    final isGemini = _isGeminiEndpoint(settings.baseUrl, settings.providerId);
    final uri = _buildChatCompletionsUri(settings.baseUrl, settings.providerId);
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

      // Auto-recover from 404 on Gemini (wrong OpenAI path or deprecated model ID)
      if (isGemini && resp.statusCode == 404) {
        final directReply = await _tryGeminiNativeGenerate(
          apiKey: settings.apiKey,
          model: settings.model,
          systemPrompt: sysPrompt,
          conversation: messages,
        );
        if (directReply != null) {
          // Ensure baseUrl is normalized for future OpenAI-compat calls too
          if (!settings.baseUrl.contains('/openai')) {
            await settings.setBaseUrl('https://generativelanguage.googleapis.com/v1beta/openai');
          }
          return directReply;
        }

        try {
          final available = await fetchAvailableGeminiModels(settings.apiKey);
          if (available.isNotEmpty) {
            final bestModel = _pickBestGeminiModel(available);
            final retryReply = await _tryGeminiNativeGenerate(
              apiKey: settings.apiKey,
              model: bestModel,
              systemPrompt: sysPrompt,
              conversation: messages,
            );
            if (retryReply != null) {
              await settings.setModel(bestModel);
              await settings.setBaseUrl('https://generativelanguage.googleapis.com/v1beta/openai');
              return retryReply;
            }
          }
        } catch (e) {
          debugPrint('[AiService] Gemini auto-discovery failed: $e');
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

    final uri = _buildChatCompletionsUri(settings.baseUrl, settings.providerId);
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
      if (j is List && j.isNotEmpty && j.first is Map) {
        final first = j.first as Map;
        if (first['error'] is Map) {
          return (first['error']['message'] ?? raw).toString();
        }
      }
      if (j is Map && j['error'] is Map) {
        return (j['error']['message'] ?? raw).toString();
      }
    } catch (_) {}
    return raw.length > 220 ? raw.substring(0, 220) : raw;
  }
}
