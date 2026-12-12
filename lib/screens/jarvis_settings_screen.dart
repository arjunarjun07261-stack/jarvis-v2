import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../models/app_mode.dart';
import '../services/edge_tts_service.dart';
import '../services/native_bridge_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../widgets/tactical_dialogs.dart';

class JarvisSettingsScreen extends StatefulWidget {
  const JarvisSettingsScreen({super.key});

  @override
  State<JarvisSettingsScreen> createState() => _JarvisSettingsScreenState();
}

class _JarvisSettingsScreenState extends State<JarvisSettingsScreen> {
  final _settings = SettingsService.instance;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(isTelugu: _settings.isTelugu);

    return Scaffold(
      appBar: AppBar(title: Text(s.voiceSettingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          // 1. UI & Speech Language
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.languageLabel,
                      style: const TextStyle(
                          color: AppColors.cyan, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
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
                        if (!_settings.neuralVoice.startsWith('te-IN')) {
                          await _settings.setNeuralVoice('te-IN-ShrutiNeural');
                        }
                      }
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: 14),
                  Text(s.speechLocaleLabel,
                      style: const TextStyle(
                          color: AppColors.cyan, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    key: ValueKey(_settings.speechLocale),
                    initialValue: _settings.speechLocale,
                    dropdownColor: AppColors.bgSurface,
                    items: const [
                      DropdownMenuItem(value: 'te-IN', child: Text('Telugu (India) - te-IN')),
                      DropdownMenuItem(value: 'en-IN', child: Text('English (India) - en-IN')),
                      DropdownMenuItem(value: 'en-US', child: Text('English (US) - en-US')),
                      DropdownMenuItem(value: 'en-GB', child: Text('English (UK) - en-GB')),
                      DropdownMenuItem(value: 'hi-IN', child: Text('Hindi (India) - hi-IN')),
                    ],
                    onChanged: (v) async {
                      if (v != null) {
                        await _settings.setSpeechLocale(v);
                        setState(() {});
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // 2. Neural TTS Voice Picker
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.neuralVoiceLabel,
                      style: const TextStyle(
                          color: AppColors.cyan, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    key: ValueKey(_settings.neuralVoice),
                    initialValue: _settings.neuralVoice,
                    isExpanded: true,
                    dropdownColor: AppColors.bgSurface,
                    items: SettingsService.neuralVoices
                        .map((v) => DropdownMenuItem(value: v.id, child: Text(v.label)))
                        .toList(),
                    onChanged: (v) async {
                      if (v != null) {
                        await _settings.setNeuralVoice(v);
                        setState(() {});
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.t('Ultra-Realistic Studio Neural Voice',
                        'స్టూడియో న్యూరల్ వాయిస్ (Edge TTS)')),
                    subtitle: Text(s.t('Auto-falls back to device TTS when offline',
                        'ఆఫ్‌లైన్‌లో ఉన్నప్పుడు ఫోన్ TTS వాడుతుంది')),
                    value: _settings.useNeuralVoice,
                    onChanged: (v) async {
                      await _settings.setUseNeuralVoice(v);
                      setState(() {});
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.t('Auto-Speak Replies', 'సమాధానాలను స్వయంగా చదువు')),
                    value: _settings.autoSpeak,
                    onChanged: (v) async {
                      await _settings.setAutoSpeak(v);
                      setState(() {});
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.t('Always-On "Hey Jarvis" Wake Mode',
                        'ఎల్లప్పుడూ వినే "హే జార్విస్" మోడ్')),
                    value: _settings.alwaysOnWake,
                    onChanged: (v) async {
                      await _settings.setAlwaysOnWake(v);
                      if (v) {
                        await NativeBridgeService.instance.startAlwaysOnService();
                      } else {
                        await NativeBridgeService.instance.stopAlwaysOnService();
                      }
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => EdgeTtsService.instance.speak(s.testVoiceSample),
                      icon: const Icon(Icons.graphic_eq_rounded),
                      label: Text(s.testVoice),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // 3. Hologram HUD Style Selector
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.hudStyleLabel,
                      style: const TextStyle(
                          color: AppColors.cyan, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  ...JarvisScreenStyle.values.map((style) {
                    final selected = _settings.jarvisScreenStyle == style;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected ? AppColors.cyan : AppColors.borderCyan.withValues(alpha: 0.3),
                          width: selected ? 1.6 : 1,
                        ),
                        color: selected ? AppColors.cyan.withValues(alpha: 0.1) : Colors.transparent,
                      ),
                      child: ListTile(
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.asset(style.assetPath,
                              width: 46, height: 46, fit: BoxFit.cover),
                        ),
                        title: Text(style.label(_settings.isTelugu),
                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                        trailing: Icon(
                          selected ? Icons.radio_button_checked : Icons.radio_button_off,
                          color: selected ? AppColors.cyan : AppColors.textSecondary,
                        ),
                        onTap: () async {
                          await _settings.setJarvisScreenStyle(style);
                          setState(() {});
                        },
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // 4. Personality & Hermes
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.t('Personality Archetype', 'పర్సనాలిటీ స్టైల్'),
                      style: const TextStyle(
                          color: AppColors.cyan, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<PersonalityArchetype>(
                    initialValue: _settings.archetype,
                    isExpanded: true,
                    dropdownColor: AppColors.bgSurface,
                    items: PersonalityArchetype.values
                        .map((a) => DropdownMenuItem(
                            value: a, child: Text(a.label(_settings.isTelugu))))
                        .toList(),
                    onChanged: (v) async {
                      if (v != null) {
                        await _settings.setArchetype(v);
                        setState(() {});
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => TacticalDialogs.showHermesEditor(context, s),
                          icon: const Icon(Icons.psychology_rounded),
                          label: Text(s.t('Hermes Memory', 'హెర్మెస్ మెమరీ')),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => TacticalDialogs.showMacroManager(context, s),
                          icon: const Icon(Icons.bolt_rounded),
                          label: Text(s.quickMacros),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
