import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_mode.dart';
import '../models/skill.dart';

class AiProviderPreset {
  final String id;
  final String name;
  final String baseUrl;
  final String defaultModel;
  final bool requiresKey;

  const AiProviderPreset({
    required this.id,
    required this.name,
    required this.baseUrl,
    required this.defaultModel,
    this.requiresKey = true,
  });
}

class NeuralVoiceOption {
  final String id;
  final String label;
  final String locale;
  final String gender;

  const NeuralVoiceOption({
    required this.id,
    required this.label,
    required this.locale,
    required this.gender,
  });
}

class SettingsService extends ChangeNotifier {
  static final SettingsService instance = SettingsService._();
  SettingsService._();

  static const List<AiProviderPreset> providers = [
    AiProviderPreset(
      id: 'gemini',
      name: 'Google Gemini',
      baseUrl: 'https://generativelanguage.googleapis.com/v1beta/openai',
      defaultModel: 'gemini-2.5-flash',
    ),
    AiProviderPreset(
      id: 'openai',
      name: 'OpenAI',
      baseUrl: 'https://api.openai.com/v1',
      defaultModel: 'gpt-4o-mini',
    ),
    AiProviderPreset(
      id: 'deepseek',
      name: 'DeepSeek',
      baseUrl: 'https://api.deepseek.com/v1',
      defaultModel: 'deepseek-chat',
    ),
    AiProviderPreset(
      id: 'openrouter',
      name: 'OpenRouter',
      baseUrl: 'https://openrouter.ai/api/v1',
      defaultModel: 'google/gemini-2.0-flash-001',
    ),
    AiProviderPreset(
      id: 'nvidia',
      name: 'NVIDIA NIM',
      baseUrl: 'https://integrate.api.nvidia.com/v1',
      defaultModel: 'meta/llama-3.3-70b-instruct',
    ),
    AiProviderPreset(
      id: 'ollama',
      name: 'Ollama (Local / Termux)',
      baseUrl: 'http://127.0.0.1:11434/v1',
      defaultModel: 'llama3.2',
      requiresKey: false,
    ),
    AiProviderPreset(
      id: 'custom',
      name: 'Custom (OpenAI-compatible)',
      baseUrl: 'https://api.openai.com/v1',
      defaultModel: 'gpt-4o-mini',
    ),
  ];

  static const List<NeuralVoiceOption> neuralVoices = [
    NeuralVoiceOption(
      id: 'te-IN-ShrutiNeural',
      label: 'Shruti (Telugu Neural - Aurora Female)',
      locale: 'te-IN',
      gender: 'Female',
    ),
    NeuralVoiceOption(
      id: 'te-IN-MohanNeural',
      label: 'Mohan (Telugu Neural - Male)',
      locale: 'te-IN',
      gender: 'Male',
    ),
    NeuralVoiceOption(
      id: 'en-IN-NeerjaNeural',
      label: 'Neerja (Indian English - Female)',
      locale: 'en-IN',
      gender: 'Female',
    ),
    NeuralVoiceOption(
      id: 'en-IN-PrabhatNeural',
      label: 'Prabhat (Indian English - Male)',
      locale: 'en-IN',
      gender: 'Male',
    ),
    NeuralVoiceOption(
      id: 'en-GB-RyanNeural',
      label: 'Ryan (British Neural - Classic Jarvis)',
      locale: 'en-GB',
      gender: 'Male',
    ),
    NeuralVoiceOption(
      id: 'en-IE-EmilyNeural',
      label: 'Emily (Irish Neural - F.R.I.D.A.Y.)',
      locale: 'en-IE',
      gender: 'Female',
    ),
    NeuralVoiceOption(
      id: 'en-US-GuyNeural',
      label: 'Guy (US Neural - Studio)',
      locale: 'en-US',
      gender: 'Male',
    ),
    NeuralVoiceOption(
      id: 'hi-IN-SwaraNeural',
      label: 'Swara (Hindi Neural - Female)',
      locale: 'hi-IN',
      gender: 'Female',
    ),
    NeuralVoiceOption(
      id: 'hi-IN-MadhurNeural',
      label: 'Madhur (Hindi Neural - Male)',
      locale: 'hi-IN',
      gender: 'Male',
    ),
  ];

  late SharedPreferences _prefs;
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    _prefs = await SharedPreferences.getInstance();
    _initialized = true;
  }

  bool get onboardingDone => _prefs.getBool('onboarding_done_v2') ?? false;
  Future<void> setOnboardingDone(bool v) async {
    await _prefs.setBool('onboarding_done_v2', v);
    notifyListeners();
  }

  // Bilingual UI: 'te' (Telugu default/requested) or 'en'
  String get uiLanguage => _prefs.getString('ui_language_v2') ?? 'te';
  bool get isTelugu => uiLanguage == 'te';
  Future<void> setUiLanguage(String lang) async {
    await _prefs.setString('ui_language_v2', lang);
    notifyListeners();
  }

  // Voice Recognition locale: te-IN, en-IN, en-US, hi-IN
  String get speechLocale => _prefs.getString('speech_locale_v2') ?? 'te-IN';
  Future<void> setSpeechLocale(String locale) async {
    await _prefs.setString('speech_locale_v2', locale);
    notifyListeners();
  }

  // AI Provider settings
  String get providerId => _prefs.getString('ai_provider_v2') ?? 'gemini';
  Future<void> setProviderId(String id) async {
    await _prefs.setString('ai_provider_v2', id);
    final preset = providers.firstWhere((p) => p.id == id, orElse: () => providers.first);
    await _prefs.setString('ai_base_url_v2', preset.baseUrl);
    await _prefs.setString('ai_model_v2', preset.defaultModel);
    notifyListeners();
  }

  String get baseUrl =>
      _prefs.getString('ai_base_url_v2') ??
      providers.firstWhere((p) => p.id == providerId, orElse: () => providers.first).baseUrl;
  Future<void> setBaseUrl(String v) async {
    await _prefs.setString('ai_base_url_v2', v.trim());
    notifyListeners();
  }

  String get model =>
      _prefs.getString('ai_model_v2') ??
      providers.firstWhere((p) => p.id == providerId, orElse: () => providers.first).defaultModel;
  Future<void> setModel(String v) async {
    await _prefs.setString('ai_model_v2', v.trim());
    notifyListeners();
  }

  String get apiKey => _prefs.getString('ai_api_key_${providerId}_v2') ?? '';
  Future<void> setApiKey(String v) async {
    await _prefs.setString('ai_api_key_${providerId}_v2', v.trim());
    notifyListeners();
  }

  // HUD & Mode
  AppMode get appMode {
    final raw = _prefs.getString('app_mode_v2');
    return AppMode.values.firstWhere((m) => m.name == raw, orElse: () => AppMode.jarvis);
  }

  Future<void> setAppMode(AppMode mode) async {
    await _prefs.setString('app_mode_v2', mode.name);
    notifyListeners();
  }

  JarvisScreenStyle get jarvisScreenStyle =>
      JarvisScreenStyleExt.fromString(_prefs.getString('jarvis_screen_style_v21'));

  Future<void> setJarvisScreenStyle(JarvisScreenStyle style) async {
    await _prefs.setString('jarvis_screen_style_v21', style.id);
    notifyListeners();
  }

  // Voice & TTS
  bool get useNeuralVoice => _prefs.getBool('jarvis_use_neural_voice') ?? true;
  Future<void> setUseNeuralVoice(bool v) async {
    await _prefs.setBool('jarvis_use_neural_voice', v);
    notifyListeners();
  }

  String get neuralVoice => _prefs.getString('jarvis_neural_voice') ?? 'te-IN-ShrutiNeural';
  Future<void> setNeuralVoice(String v) async {
    await _prefs.setString('jarvis_neural_voice', v);
    notifyListeners();
  }

  bool get autoSpeak => _prefs.getBool('jarvis_auto_speak_enabled') ?? true;
  Future<void> setAutoSpeak(bool v) async {
    await _prefs.setBool('jarvis_auto_speak_enabled', v);
    notifyListeners();
  }

  bool get alwaysOnWake => _prefs.getBool('jarvis_always_on') ?? false;
  Future<void> setAlwaysOnWake(bool v) async {
    await _prefs.setBool('jarvis_always_on', v);
    notifyListeners();
  }

  bool get voiceConfirmEnabled =>
      _prefs.getBool('proactive_voice_confirmation_enabled') ?? true;
  Future<void> setVoiceConfirmEnabled(bool v) async {
    await _prefs.setBool('proactive_voice_confirmation_enabled', v);
    notifyListeners();
  }

  // Personality
  PersonalityArchetype get archetype =>
      PersonalityArchetypeExt.fromString(_prefs.getString('personality_archetype'));
  Future<void> setArchetype(PersonalityArchetype a) async {
    await _prefs.setString('personality_archetype', a.name);
    notifyListeners();
  }

  String get userName => _prefs.getString('user_display_name_v2') ?? 'Sir';
  Future<void> setUserName(String v) async {
    await _prefs.setString('user_display_name_v2', v.trim().isEmpty ? 'Sir' : v.trim());
    notifyListeners();
  }

  // Hermes Self-Evolution Markdown Context
  static const String defaultSoulMd = '''# SOUL.md — JARVIS v2 Core Persona
- Identity: JARVIS v2 (Aurora Neural Core), an intelligent bilingual Telugu & English AI phone co-pilot.
- Tone: Respectful, razor-sharp, proactive, warm, and loyal.
- Language rule: Reply in natural Telugu when spoken/asked in Telugu; reply in crisp English when asked in English.
- Ethics: Never perform destructive device actions without explicit confirmation.''';

  static const String defaultUserMd = '''# USER.md — Operator Profile
- Preferred languages: Telugu (te-IN) & English (en-IN)
- Visual HUD: Aurora Neural Hologram v2
- Timezone: Asia/Kolkata (IST)''';

  static const String defaultAgentMd = '''# AGENT.md — Learned Skills & Device Capabilities
- Accessibility UI automation (tap, swipe, dumpScreen, text input)
- Shizuku shell bridge (when authorized)
- Sentry anti-theft motion watchdog & Code Black hardware lockout
- Macros & Proactive daily briefings''';

  String get hermesSoulMd => _prefs.getString('hermes_soul_md_v1') ?? defaultSoulMd;
  String get hermesUserMd => _prefs.getString('hermes_user_md_v1') ?? defaultUserMd;
  String get hermesAgentMd => _prefs.getString('hermes_agent_md_v1') ?? defaultAgentMd;

  Future<void> setHermesFiles({String? soul, String? user, String? agent}) async {
    if (soul != null) await _prefs.setString('hermes_soul_md_v1', soul);
    if (user != null) await _prefs.setString('hermes_user_md_v1', user);
    if (agent != null) await _prefs.setString('hermes_agent_md_v1', agent);
    await _prefs.setString('hermes_last_evolved_v1', DateTime.now().toIso8601String());
    notifyListeners();
  }

  Future<void> resetHermesFiles() async {
    await setHermesFiles(soul: defaultSoulMd, user: defaultUserMd, agent: defaultAgentMd);
  }

  // Security & External integrations
  String get telegramBotToken => _prefs.getString('telegram_bot_token_v2') ?? '';
  String get telegramChatId => _prefs.getString('telegram_chat_id_v2') ?? '';
  Future<void> setTelegramConfig(String token, String chatId) async {
    await _prefs.setString('telegram_bot_token_v2', token.trim());
    await _prefs.setString('telegram_chat_id_v2', chatId.trim());
    notifyListeners();
  }

  String get homeAssistantUrl =>
      _prefs.getString('ha_url_v2') ?? 'http://homeassistant.local:8123';
  String get homeAssistantToken => _prefs.getString('ha_token_v2') ?? '';
  Future<void> setHomeAssistant(String url, String token) async {
    await _prefs.setString('ha_url_v2', url.trim());
    await _prefs.setString('ha_token_v2', token.trim());
    notifyListeners();
  }

  String get codeBlackPin => _prefs.getString('code_black_pin_v2') ?? '0070';
  Future<void> setCodeBlackPin(String pin) async {
    await _prefs.setString('code_black_pin_v2', pin.trim().isEmpty ? '0070' : pin.trim());
    notifyListeners();
  }

  // Macros & Notes & Todos
  List<MacroSkill> getMacros() {
    final raw = _prefs.getString('jarvis_macros_v2');
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .map((e) => MacroSkill.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveMacros(List<MacroSkill> macros) async {
    await _prefs.setString(
      'jarvis_macros_v2',
      jsonEncode(macros.map((m) => m.toJson()).toList()),
    );
    notifyListeners();
  }

  List<String> getNotes() => _prefs.getStringList('jarvis_notes_knowledge_v1') ?? [];
  Future<void> addNote(String note) async {
    final list = List<String>.from(getNotes())..insert(0, note);
    await _prefs.setStringList('jarvis_notes_knowledge_v1', list);
    notifyListeners();
  }

  List<String> getTodos() => _prefs.getStringList('jarvis_todos_v1') ?? [];
  Future<void> saveTodos(List<String> todos) async {
    await _prefs.setStringList('jarvis_todos_v1', todos);
    notifyListeners();
  }
}
