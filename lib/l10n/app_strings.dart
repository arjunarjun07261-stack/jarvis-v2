class AppStrings {
  final bool isTelugu;
  const AppStrings({required this.isTelugu});

  String t(String en, String te) => isTelugu ? te : en;

  String get appTitle => 'JARVIS v2.1';
  String get subtitle => t(
        'AURORA NEURAL CORE // v2.1.0',
        'అరోరా న్యూరల్ కోర్ // v2.1.0',
      );

  // Modes
  String get modeChat => t('Chat', 'చాట్');
  String get modeAgent => t('Agent', 'ఏజెంట్');
  String get modeJarvis => 'JARVIS';

  // HUD Status
  String get standbyStatus => t(
        'STANDBY // SAY "HEY JARVIS"',
        'సిద్ధంగా ఉంది // "హే జార్విస్" అనండి',
      );
  String get listeningStatus => t(
        'LISTENING // VOICE STREAM ACTIVE',
        'వింటోంది // వాయిస్ ఇన్‌పుట్ యాక్టివ్',
      );
  String get thinkingStatus => t(
        'NEURAL INTERFACE // PROCESSING',
        'న్యూరల్ ఇంటర్‌ఫేస్ // ఆలోచిస్తోంది',
      );
  String get speakingStatus => t(
        'VOCAL MATRIX // SPEAKING',
        'వాయిస్ అవుట్‌పుట్ // మాట్లాడుతోంది',
      );
  String get executingStatus => t(
        'AUTONOMOUS AGENT // EXECUTING',
        'ఆటోమేషన్ // పని చేస్తోంది',
      );
  String get sentryStatus => t(
        'SENTRY PROTOCOL // ARMED',
        'సెంట్రీ సెక్యూరిటీ // యాక్టివ్',
      );

  // Panels (matching Aurora Hologram reference UI)
  String get neuralInterface => 'NEURAL INTERFACE';
  String get aiCoreSystems => 'AI CORE SYSTEMS';
  String get dataStream => 'DATA STREAM';
  String get cognition => t('COGNITION', 'జ్ఞాన శక్తి');
  String get learningRate => t('LEARNING RATE', 'అభ్యాస వేగం');
  String get neuralNodes => t('NEURAL NODES', 'న్యూరల్ నోడ్స్');
  String get uptime => t('UPTIME', 'యాక్టివ్ టైమ్');

  // Input & Actions
  String get askHintChat => t(
        'Ask JARVIS anything in English or Telugu...',
        'తెలుగు లేదా ఇంగ్లీష్‌లో జార్విస్‌ను ఏదైనా అడగండి...',
      );
  String get askHintAgent => t(
        'Give an autonomous phone task (e.g., Open YouTube & search...)',
        'ఫోన్ పని చెప్పండి (ఉదా: YouTube ఓపెన్ చేసి search చెయ్...)',
      );
  String get askHintJarvis => t(
        'Speak or type a command ("Sentry", "Code Black", "Telugu")...',
        'వాయిస్ లేదా టెక్స్ట్ కమాండ్ ఇవ్వండి ("సెంట్రీ", "వార్తలు", "ట్రాన్స్‌లేట్")...',
      );

  // Quick Actions
  String get quickBriefing => t('Briefing', 'రోజువారీ బ్రీఫింగ్');
  String get quickSentry => t('Sentry', 'సెంట్రీ');
  String get quickCodeBlack => t('Code Black', 'కోడ్ బ్లాక్');
  String get quickRadar => t('Airspace', 'ఎయిర్‌స్పేస్ రాడార్');
  String get quickNetwork => t('Net Audit', 'నెట్‌వర్క్ ఆడిట్');
  String get quickOptical => t('Optical Eye', 'ఆప్టికల్ ఐ');
  String get quickPolyglot => t('Translator', 'ట్రాన్స్‌లేటర్');
  String get quickReactor => t('Reactor', 'బ్యాటరీ కోర్');
  String get quickHermes => t('Hermes', 'హెర్మెస్ మెమరీ');
  String get quickCopilot => t('Copilot', 'ఫ్లోటింగ్ బబుల్');
  String get quickMacros => t('Macros', 'మాక్రోస్');

  // Settings & Permissions
  String get settingsTitle => t('JARVIS Control Center', 'జార్విస్ సెట్టింగ్స్');
  String get permissionsTitle => t('System Permissions', 'సిస్టమ్ పర్మిషన్లు');
  String get voiceSettingsTitle => t('Voice, Telugu TTS & HUD', 'తెలుగు వాయిస్ & HUD');
  String get languageLabel => t('Interface Language', 'యాప్ భాష');
  String get speechLocaleLabel => t('Voice Recognition Language', 'వాయిస్ రికగ్నిషన్ భాష');
  String get neuralVoiceLabel => t('Studio Neural Voice', 'న్యూరల్ స్టూడియో వాయిస్');
  String get hudStyleLabel => t('Hologram HUD Visual Style', 'హోలోగ్రామ్ HUD స్టైల్');
  String get aiProviderLabel => t('AI Model Provider', 'AI మోడల్ ప్రొవైడర్');
  String get apiKeyLabel => t('API Key (stored on device only)', 'API కీ (మీ ఫోన్‌లోనే సురక్షితంగా ఉంటుంది)');
  String get save => t('Save', 'సేవ్ చెయ్');
  String get cancel => t('Cancel', 'రద్దు');
  String get testVoice => t('Test Voice', 'వాయిస్ టెస్ట్');
  String get testVoiceSample => t(
        'Hello sir. I am your personal AI assistant. JARVIS version 2.1 is online.',
        'నమస్కారం! జార్విస్ వర్షన్ 2.1 సిద్ధంగా ఉంది. మీకు ఏ సహాయం కావాలన్నా అడగండి.',
      );
}
