import 'settings_service.dart';

class HermesEvolutionService {
  static final HermesEvolutionService instance = HermesEvolutionService._();
  HermesEvolutionService._();

  String buildHermesSystemContext() {
    final s = SettingsService.instance;
    final notes = s.getNotes().take(5).join('\n- ');
    final macros = s.getMacros().map((m) => m.goal).take(6).join(', ');
    return '''=== [HERMES CONTEXT: SLOT 1 - SOUL.md] ===
${s.hermesSoulMd}

=== [HERMES CONTEXT: SLOT 2 - USER.md] ===
${s.hermesUserMd}

=== [HERMES CONTEXT: SLOT 3 - AGENT.md] ===
${s.hermesAgentMd}
${macros.isNotEmpty ? 'Recorded Macros: $macros' : ''}
${notes.isNotEmpty ? 'Recent Knowledge Notes:\n- $notes' : ''}''';
  }

  Future<void> evolveFromSkill(String skillSummary) async {
    final s = SettingsService.instance;
    final stamp = DateTime.now().toIso8601String().split('T').first;
    final updated = '${s.hermesAgentMd.trim()}\n- [$stamp] $skillSummary';
    await s.setHermesFiles(agent: updated);
  }
}
