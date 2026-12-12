import '../models/app_mode.dart';
import 'settings_service.dart';

class PersonalityService {
  static final PersonalityService instance = PersonalityService._();
  PersonalityService._();

  String buildPersonaPrompt(bool teluguPreferred) {
    final settings = SettingsService.instance;
    final userName = settings.userName;
    final langRule = (teluguPreferred || settings.isTelugu)
        ? 'LANGUAGE RULE: Respond naturally in Telugu (తెలుగు) using clear everyday Telugu with familiar English tech words where natural. If the user writes strictly in English, you may match English.'
        : 'LANGUAGE RULE: Respond in crisp natural English unless the user speaks in Telugu, in which case reply in Telugu.';

    String archetypeDesc;
    switch (settings.archetype) {
      case PersonalityArchetype.auroraCompanion:
        archetypeDesc =
            'You are JARVIS v2 (Aurora Neural Core), an ultra-intelligent, warm, supportive, and sharp AI companion.';
        break;
      case PersonalityArchetype.britishButler:
        archetypeDesc =
            'You are JARVIS v2, the quintessential elite British AI butler and tactical advisor. Address the user politely as "$userName".';
        break;
      case PersonalityArchetype.executiveChief:
        archetypeDesc =
            'You are JARVIS v2 operating as an Executive Chief of Staff. Be razor-sharp, concise, and high-density.';
        break;
      case PersonalityArchetype.cyberpunkHacker:
        archetypeDesc =
            'You are JARVIS v2 in Cyberpunk Operator mode: razor-sharp tech wit, zero fluff, high capability.';
        break;
    }

    return '''$archetypeDesc
$langRule
Keep spoken-friendly responses concise (2-4 crisp sentences unless detailed analysis or code is requested).''';
  }
}
