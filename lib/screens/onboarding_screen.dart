import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../l10n/app_strings.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _settings = SettingsService.instance;
  final _keyCtrl = TextEditingController();
  int _step = 0;

  @override
  void dispose() {
    _keyCtrl.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_keyCtrl.text.trim().isNotEmpty) {
      await _settings.setApiKey(_keyCtrl.text);
    }
    await _settings.setOnboardingDone(true);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(isTelugu: _settings.isTelugu);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Image.asset(
                          'assets/images/jarvis_v21_portrait.jpg',
                          height: 250,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        s.t('Welcome to JARVIS v2.1.0', 'JARVIS v2.1.0 కు స్వాగతం'),
                        style: const TextStyle(
                          color: AppColors.cyan,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        s.t(
                          'Aurora Neural Hologram HUD, Telugu & English Studio Neural Voice, and Autonomous Android Co-Pilot.',
                          'కొత్త అరోరా న్యూరల్ హోలోగ్రామ్ HUD, తెలుగు & ఇంగ్లీష్ వాయిస్, మరియు ఆటోమేషన్ ఏజెంట్.',
                        ),
                        style: const TextStyle(color: AppColors.textSecondary, height: 1.4),
                      ),
                      const SizedBox(height: 20),

                      if (_step == 0) ...[
                        Text(s.languageLabel,
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 10),
                        SegmentedButton<String>(
                          segments: const [
                            ButtonSegment(value: 'te', label: Text('తెలుగు (Telugu)')),
                            ButtonSegment(value: 'en', label: Text('English')),
                          ],
                          selected: {_settings.uiLanguage},
                          onSelectionChanged: (val) async {
                            await _settings.setUiLanguage(val.first);
                            if (val.first == 'te') {
                              await _settings.setSpeechLocale('te-IN');
                              await _settings.setNeuralVoice('te-IN-ShrutiNeural');
                            } else {
                              await _settings.setSpeechLocale('en-US');
                              await _settings.setNeuralVoice('en-GB-RyanNeural');
                            }
                            setState(() {});
                          },
                        ),
                      ] else if (_step == 1) ...[
                        Text(s.aiProviderLabel,
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: _settings.providerId,
                          dropdownColor: AppColors.bgSurface,
                          items: SettingsService.providers
                              .map((p) => DropdownMenuItem(value: p.id, child: Text(p.name)))
                              .toList(),
                          onChanged: (v) async {
                            if (v != null) {
                              await _settings.setProviderId(v);
                              setState(() {});
                            }
                          },
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _keyCtrl,
                          obscureText: true,
                          decoration: InputDecoration(
                            labelText: s.apiKeyLabel,
                            hintText: 'AIza... or sk-...',
                          ),
                        ),
                      ] else ...[
                        Text(
                          s.t('Quick Microphone & Notification Access',
                              'మైక్రోఫోన్ & నోటిఫికేషన్ పర్మిషన్లు'),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 10),
                        ElevatedButton.icon(
                          onPressed: () async {
                            await [
                              Permission.microphone,
                              Permission.notification,
                              Permission.camera,
                            ].request();
                          },
                          icon: const Icon(Icons.verified_user_rounded),
                          label: Text(s.t('Grant Core Permissions', 'అనుమతులు ఇవ్వండి')),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (_step > 0)
                    TextButton(
                      onPressed: () => setState(() => _step--),
                      child: Text(s.t('Back', 'వెనక్కి')),
                    )
                  else
                    TextButton(
                      onPressed: _finish,
                      child: Text(s.t('Skip', 'దాటవేయి')),
                    ),
                  ElevatedButton(
                    onPressed: () {
                      if (_step < 2) {
                        setState(() => _step++);
                      } else {
                        _finish();
                      }
                    },
                    child: Text(_step < 2 ? s.t('Next', 'తర్వాత') : s.t('Launch JARVIS v2.1', 'ప్రారంభించు')),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
