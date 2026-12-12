enum AppMode { chat, agent, jarvis }

enum JarvisScreenStyle {
  auroraNeuralV21,
  auroraHologram,
  arcReactorCyan,
  arcReactorGold,
  hologramSuitCyan,
  hologramSuitGold,
  hologramSuitPurple,
}

extension JarvisScreenStyleExt on JarvisScreenStyle {
  String get id => name;

  String label(bool isTelugu) {
    switch (this) {
      case JarvisScreenStyle.auroraNeuralV21:
        return isTelugu ? 'అరోరా లైవ్ HUD పోర్ట్రెయిట్ (v2.1)' : 'Aurora Live HUD Portrait (v2.1)';
      case JarvisScreenStyle.auroraHologram:
        return isTelugu ? 'అరోరా టేబుల్ హోలోగ్రామ్ (v2.0)' : 'Aurora Table Hologram (v2.0)';
      case JarvisScreenStyle.arcReactorCyan:
        return isTelugu ? 'ఆర్క్ రియాక్టర్ సియాన్' : 'Arc Reactor Core (Cyan)';
      case JarvisScreenStyle.arcReactorGold:
        return isTelugu ? 'ఆర్క్ రియాక్టర్ గోల్డ్' : 'Arc Reactor Core (Gold)';
      case JarvisScreenStyle.hologramSuitCyan:
        return isTelugu ? '3D సూట్ సియాన్' : '3D Hologram Suit (Cyan)';
      case JarvisScreenStyle.hologramSuitGold:
        return isTelugu ? '3D సూట్ గోల్డ్' : '3D Hologram Suit (Gold)';
      case JarvisScreenStyle.hologramSuitPurple:
        return isTelugu ? '3D సూట్ పర్పుల్' : '3D Hologram Suit (Purple)';
    }
  }

  String get assetPath {
    switch (this) {
      case JarvisScreenStyle.auroraNeuralV21:
        return 'assets/images/jarvis_v21_portrait.jpg';
      case JarvisScreenStyle.auroraHologram:
        return 'assets/images/jarvis_aurora_hologram.jpg';
      case JarvisScreenStyle.arcReactorCyan:
        return 'assets/images/jarvis_core_cyan.png';
      case JarvisScreenStyle.arcReactorGold:
        return 'assets/images/jarvis_core_gold.png';
      case JarvisScreenStyle.hologramSuitCyan:
        return 'assets/images/jarvis_male_hologram.png';
      case JarvisScreenStyle.hologramSuitGold:
        return 'assets/images/jarvis_male_hologram_gold.png';
      case JarvisScreenStyle.hologramSuitPurple:
        return 'assets/images/jarvis_male_hologram_purple.png';
    }
  }

  static JarvisScreenStyle fromString(String? raw) {
    return JarvisScreenStyle.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => JarvisScreenStyle.auroraNeuralV21,
    );
  }
}

enum JarvisPhase {
  standby,
  listening,
  thinking,
  speaking,
  executing,
  sentry,
  codeBlack,
}

enum PersonalityArchetype {
  auroraCompanion,
  britishButler,
  executiveChief,
  cyberpunkHacker,
}

extension PersonalityArchetypeExt on PersonalityArchetype {
  String label(bool isTelugu) {
    switch (this) {
      case PersonalityArchetype.auroraCompanion:
        return isTelugu ? 'అరోరా (సహజమైన తెలుగు/ఇంగ్లీష్ AI)' : 'Aurora (Warm Neural AI)';
      case PersonalityArchetype.britishButler:
        return isTelugu ? 'జార్విస్ (బ్రిటిష్ స్టైల్)' : 'Jarvis (Classic Butler)';
      case PersonalityArchetype.executiveChief:
        return isTelugu ? 'ఎగ్జిక్యూటివ్ చీఫ్ (షార్ట్ & షార్ప్)' : 'Executive Chief of Staff';
      case PersonalityArchetype.cyberpunkHacker:
        return isTelugu ? 'సైబర్‌పంక్ హ్యాకర్' : 'Cyberpunk Operator';
    }
  }

  static PersonalityArchetype fromString(String? raw) {
    return PersonalityArchetype.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => PersonalityArchetype.auroraCompanion,
    );
  }
}
