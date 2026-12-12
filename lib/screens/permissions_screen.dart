import 'package:flutter/material.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'package:permission_handler/permission_handler.dart';
import '../l10n/app_strings.dart';
import '../services/native_bridge_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';

class PermissionsScreen extends StatefulWidget {
  const PermissionsScreen({super.key});

  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen> {
  bool _mic = false;
  bool _camera = false;
  bool _contacts = false;
  bool _sms = false;
  bool _notif = false;
  bool _accessibility = false;
  bool _overlay = false;
  bool _notifListener = false;
  bool _shizukuActive = false;
  bool _shizukuGranted = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final mic = await Permission.microphone.isGranted;
    final cam = await Permission.camera.isGranted;
    final contacts = await Permission.contacts.isGranted;
    final sms = await Permission.sms.isGranted;
    final notif = await Permission.notification.isGranted;
    final acc = await NativeBridgeService.instance.isAccessibilityEnabled();
    final ovl = await FlutterOverlayWindow.isPermissionGranted();
    final nls = await NativeBridgeService.instance.isNotificationListenerEnabled();
    final shi = await NativeBridgeService.instance.getShizukuStatus();

    if (!mounted) return;
    setState(() {
      _mic = mic;
      _camera = cam;
      _contacts = contacts;
      _sms = sms;
      _notif = notif;
      _accessibility = acc;
      _overlay = ovl;
      _notifListener = nls;
      _shizukuActive = shi['active'] == true;
      _shizukuGranted = shi['granted'] == true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(isTelugu: SettingsService.instance.isTelugu);
    return Scaffold(
      appBar: AppBar(
        title: Text(s.permissionsTitle),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _refresh),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          _permTile(
            title: s.t('Microphone (Voice & Wake Word)', 'మైక్రోఫోన్ (వాయిస్ కమాండ్స్)'),
            subtitle: s.t('Required for Telugu & English speech recognition', 'తెలుగు & ఇంగ్లీష్ వాయిస్ కోసం'),
            granted: _mic,
            onTap: () async {
              await Permission.microphone.request();
              _refresh();
            },
          ),
          _permTile(
            title: s.t('Accessibility Screen Control', 'యాక్సెసిబిలిటీ స్క్రీన్ కంట్రోల్'),
            subtitle: s.t('Lets Agent mode read UI & perform taps/swipes', 'ఆటోమేటిక్ ట్యాప్/స్క్రోల్ కోసం'),
            granted: _accessibility,
            onTap: () async {
              await NativeBridgeService.instance.openAccessibilitySettings();
            },
          ),
          _permTile(
            title: s.t('Floating Copilot Overlay', 'ఫ్లోటింగ్ బబుల్ ఓవర్‌లే'),
            subtitle: s.t('Display JARVIS bubble over other apps', 'ఇతర యాప్‌ల పైన బబుల్ కనిపించడానికి'),
            granted: _overlay,
            onTap: () async {
              await FlutterOverlayWindow.requestPermission();
              _refresh();
            },
          ),
          _permTile(
            title: s.t('Camera (Sentry & Jarvis Eye)', 'కెమెరా (సెంట్రీ & ఆప్టికల్ ఐ)'),
            subtitle: s.t('Intruder snapshot & optical solver', 'సెంట్రీ అలర్ట్ ఫోటో & స్కాన్ కోసం'),
            granted: _camera,
            onTap: () async {
              await Permission.camera.request();
              _refresh();
            },
          ),
          _permTile(
            title: s.t('Notification Listener (Email & SMS)', 'నోటిఫికేషన్ లిజనర్'),
            subtitle: s.t('Triage incoming messages & alerts', 'మెసేజ్/ఈమెయిల్ ట్రయాజ్ కోసం'),
            granted: _notifListener,
            onTap: () => NativeBridgeService.instance.openNotificationListenerSettings(),
          ),
          _permTile(
            title: s.t('Contacts & SMS', 'కాంటాక్ట్స్ & SMS'),
            subtitle: s.t('Voice messaging & contact search', 'మెసేజ్ & కాంటాక్ట్స్ చదవడానికి'),
            granted: _contacts && _sms,
            onTap: () async {
              await [Permission.contacts, Permission.sms].request();
              _refresh();
            },
          ),
          _permTile(
            title: s.t('Post Notifications', 'నోటిఫికేషన్లు'),
            subtitle: s.t('Proactive reminders & Always-On service', 'అలర్ట్‌లు & వాయిస్ సర్వీస్ కోసం'),
            granted: _notif,
            onTap: () async {
              await Permission.notification.request();
              _refresh();
            },
          ),
          _permTile(
            title: s.t('Shizuku Elevated Bridge', 'షిజుకు సిస్టమ్ బ్రిడ్జ్'),
            subtitle: _shizukuActive
                ? (_shizukuGranted ? 'Connected & Authorized' : 'Shizuku running — tap to authorize')
                : s.t('Start Shizuku app first for privileged shell commands', 'ముందు Shizuku యాప్ ఆన్ చేయండి'),
            granted: _shizukuGranted,
            onTap: () async {
              await NativeBridgeService.instance.requestShizukuPermission();
              _refresh();
            },
          ),
        ],
      ),
    );
  }

  Widget _permTile({
    required String title,
    required String subtitle,
    required bool granted,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Icon(
          granted ? Icons.verified_user_rounded : Icons.security_rounded,
          color: granted ? AppColors.emerald : AppColors.gold,
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
        subtitle: Text(subtitle, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
        trailing: TextButton(
          onPressed: onTap,
          child: Text(
            granted ? 'ON' : 'ENABLE',
            style: TextStyle(
              color: granted ? AppColors.emerald : AppColors.cyan,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}
