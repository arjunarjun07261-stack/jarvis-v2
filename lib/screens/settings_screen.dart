import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import 'jarvis_settings_screen.dart';
import 'permissions_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _settings = SettingsService.instance;
  late TextEditingController _apiKeyCtrl;
  late TextEditingController _baseUrlCtrl;
  late TextEditingController _modelCtrl;
  late TextEditingController _nameCtrl;
  late TextEditingController _tgTokenCtrl;
  late TextEditingController _tgChatCtrl;
  late TextEditingController _pinCtrl;
  late TextEditingController _haUrlCtrl;
  late TextEditingController _haTokenCtrl;

  @override
  void initState() {
    super.initState();
    _apiKeyCtrl = TextEditingController(text: _settings.apiKey);
    _baseUrlCtrl = TextEditingController(text: _settings.baseUrl);
    _modelCtrl = TextEditingController(text: _settings.model);
    _nameCtrl = TextEditingController(text: _settings.userName);
    _tgTokenCtrl = TextEditingController(text: _settings.telegramBotToken);
    _tgChatCtrl = TextEditingController(text: _settings.telegramChatId);
    _pinCtrl = TextEditingController(text: _settings.codeBlackPin);
    _haUrlCtrl = TextEditingController(text: _settings.homeAssistantUrl);
    _haTokenCtrl = TextEditingController(text: _settings.homeAssistantToken);
  }

  @override
  void dispose() {
    _apiKeyCtrl.dispose();
    _baseUrlCtrl.dispose();
    _modelCtrl.dispose();
    _nameCtrl.dispose();
    _tgTokenCtrl.dispose();
    _tgChatCtrl.dispose();
    _pinCtrl.dispose();
    _haUrlCtrl.dispose();
    _haTokenCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveAll() async {
    await _settings.setApiKey(_apiKeyCtrl.text);
    await _settings.setBaseUrl(_baseUrlCtrl.text);
    await _settings.setModel(_modelCtrl.text);
    await _settings.setUserName(_nameCtrl.text);
    await _settings.setTelegramConfig(_tgTokenCtrl.text, _tgChatCtrl.text);
    await _settings.setCodeBlackPin(_pinCtrl.text);
    await _settings.setHomeAssistant(_haUrlCtrl.text, _haTokenCtrl.text);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_settings.isTelugu ? 'సెట్టింగ్స్ సేవ్ చేయబడ్డాయి!' : 'Settings saved.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(isTelugu: _settings.isTelugu);

    return Scaffold(
      appBar: AppBar(title: Text(s.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          // Quick Links to Voice/HUD & Permissions
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const JarvisSettingsScreen()),
                  ),
                  icon: const Icon(Icons.record_voice_over_rounded),
                  label: Text(s.t('Voice & HUD', 'వాయిస్ & HUD')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const PermissionsScreen()),
                  ),
                  icon: const Icon(Icons.admin_panel_settings_rounded),
                  label: Text(s.t('Permissions', 'పర్మిషన్లు')),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // AI Provider Configuration
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.aiProviderLabel,
                      style: const TextStyle(color: AppColors.cyan, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: _settings.providerId,
                    dropdownColor: AppColors.bgSurface,
                    items: SettingsService.providers
                        .map((p) => DropdownMenuItem(value: p.id, child: Text(p.name)))
                        .toList(),
                    onChanged: (v) async {
                      if (v != null) {
                        await _settings.setProviderId(v);
                        setState(() {
                          _baseUrlCtrl.text = _settings.baseUrl;
                          _modelCtrl.text = _settings.model;
                          _apiKeyCtrl.text = _settings.apiKey;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _apiKeyCtrl,
                    obscureText: true,
                    decoration: InputDecoration(labelText: s.apiKeyLabel),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _modelCtrl,
                    decoration: InputDecoration(labelText: s.t('Model Name', 'మోడల్ పేరు')),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _baseUrlCtrl,
                    decoration: const InputDecoration(labelText: 'OpenAI-Compatible Base URL'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Operator Profile & Security
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.t('Operator & Cyber Defense', 'ప్రొఫైల్ & సెక్యూరిటీ'),
                      style: const TextStyle(color: AppColors.violet, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _nameCtrl,
                    decoration: InputDecoration(labelText: s.t('How JARVIS addresses you', 'మీ పేరు / సాల్యుటేషన్')),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _pinCtrl,
                    obscureText: true,
                    decoration: InputDecoration(labelText: s.t('Code Black Override PIN', 'కోడ్ బ్లాక్ PIN')),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _tgTokenCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Telegram Bot Token (Sentry Alerts)'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _tgChatCtrl,
                    decoration: const InputDecoration(labelText: 'Telegram Chat ID'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Smart Home
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Home Assistant',
                      style: TextStyle(color: AppColors.gold, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _haUrlCtrl,
                    decoration: const InputDecoration(labelText: 'Home Assistant URL'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _haTokenCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Long-Lived Access Token'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _saveAll,
              icon: const Icon(Icons.save_rounded),
              label: Text(s.save),
            ),
          ),
        ],
      ),
    );
  }
}
