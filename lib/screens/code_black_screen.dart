import 'package:flutter/material.dart';
import '../services/security_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';

class CodeBlackScreen extends StatefulWidget {
  const CodeBlackScreen({super.key});

  @override
  State<CodeBlackScreen> createState() => _CodeBlackScreenState();
}

class _CodeBlackScreenState extends State<CodeBlackScreen> {
  final _pinCtrl = TextEditingController();
  String _error = '';

  @override
  void dispose() {
    _pinCtrl.dispose();
    super.dispose();
  }

  void _attemptDisarm() {
    final ok = SecurityService.instance.disarmCodeBlack(_pinCtrl.text);
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() {
        _error = SettingsService.instance.isTelugu
            ? 'తప్పు కోడ్! Override Alpha లేదా సరైన PIN ఎంటర్ చేయండి.'
            : 'ACCESS DENIED // Invalid Override Alpha token or PIN.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final te = SettingsService.instance.isTelugu;
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: AppColors.crimson, size: 32),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'HARDWARE ISOLATION PROTOCOL // CODE BLACK',
                        style: TextStyle(
                          color: AppColors.crimson,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF140509),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.crimson.withValues(alpha: 0.6)),
                  ),
                  child: const Text(
                    '[KERNEL PANIC SIMULATION ACTIVE]\n'
                    'BIOMETRIC DATA & FRONT CAMERA TELEMETRY SECURED.\n'
                    'UNAUTHORIZED ACCESS LOCKOUT ENGAGED.\n'
                    'AWAITING OVERRIDE ALPHA AUTHORIZATION...',
                    style: TextStyle(
                      color: Color(0xFFFF8899),
                      fontFamily: 'monospace',
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _pinCtrl,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: te ? 'ఓవర్‌రైడ్ కోడ్ / PIN' : 'Override Alpha or PIN',
                    hintText: '0070 or Override Alpha',
                  ),
                  onSubmitted: (_) => _attemptDisarm(),
                ),
                if (_error.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(_error, style: const TextStyle(color: AppColors.crimson, fontSize: 12)),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.crimson),
                    onPressed: _attemptDisarm,
                    child: Text(
                      te ? 'లాకౌట్ డిజేబుల్ చెయ్' : 'AUTHORIZE OVERRIDE ALPHA',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
