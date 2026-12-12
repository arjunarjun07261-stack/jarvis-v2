import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../services/jarvis_tools_service.dart';
import '../services/native_bridge_service.dart';
import '../services/security_service.dart';
import '../services/settings_service.dart';
import '../services/task_executor.dart';
import '../theme/app_theme.dart';

class TacticalDialogs {
  static Future<void> showArcReactorTelemetry(BuildContext context, AppStrings s) async {
    final data = await NativeBridgeService.instance.getBatteryStatus();
    if (!context.mounted) return;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.bgSurface,
        title: const Text('ARC REACTOR TELEMETRY',
            style: TextStyle(color: AppColors.cyan, fontSize: 16, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/images/jarvis_core_cyan.png', height: 120),
            const SizedBox(height: 12),
            _kv(s.t('Core Charge', 'బ్యాటరీ స్థాయి'), '${data['level'] ?? '--'}%'),
            _kv(s.t('Status', 'స్థితి'),
                data['isCharging'] == true ? 'COUPLED (${data['watts']} W)' : 'RESERVES'),
            _kv(s.t('Temperature', 'ఉష్ణోగ్రత'), '${data['tempC'] ?? '--'} °C'),
            _kv(s.t('Voltage', 'వోల్టేజ్'), '${data['voltageMv'] ?? '--'} mV'),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(s.cancel)),
        ],
      ),
    );
  }

  static Future<void> showAirspaceRadar(BuildContext context, AppStrings s) async {
    final data = await SecurityService.instance.scanAirspace();
    if (!context.mounted) return;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.bgSurface,
        title: const Text('OVERHEAD AIRSPACE & ISS RADAR',
            style: TextStyle(color: AppColors.cyan, fontSize: 15, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _kv('ISS Orbital Fix', (data['issPosition'] ?? '--').toString()),
            _kv('Regional Aircraft', '${data['aircraftDetected'] ?? 0} tracked'),
            const SizedBox(height: 8),
            Text(
              s.t('Live feed via OpenSky & Open-Notify.', 'లైవ్ ఎయిర్‌స్పేస్ మరియు ISS డేటా.'),
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
        ],
      ),
    );
  }

  static Future<void> showNetworkAudit(BuildContext context, AppStrings s) async {
    final data = await SecurityService.instance.runNetworkAudit();
    if (!context.mounted) return;
    final ifaces = (data['interfaces'] as List).cast<String>();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.bgSurface,
        title: const Text('NETWORK AUDIT COMPLETE',
            style: TextStyle(color: AppColors.emerald, fontSize: 15, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _kv('Internet Uplink', data['internetOk'] == true ? 'ONLINE' : 'OFFLINE'),
            _kv('DNS Latency', '${data['dnsLatencyMs']} ms'),
            const SizedBox(height: 8),
            const Text('Active Interfaces:',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            ...ifaces.map((i) => Text('• $i',
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 12))),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
        ],
      ),
    );
  }

  static Future<void> showPolyglotDiplomat(BuildContext context, AppStrings s) async {
    final ctrl = TextEditingController();
    String target = 'Telugu';
    String output = '';
    bool loading = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: AppColors.bgSurface,
          title: const Text('POLYGLOT DIPLOMAT // TRANSLATOR',
              style: TextStyle(color: AppColors.cyan, fontSize: 15, fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: ctrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: s.t('Enter text to translate...', 'అనువదించాల్సిన వాక్యం రాయండి...'),
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: target,
                  dropdownColor: AppColors.bgSurface,
                  items: ['Telugu', 'English', 'Hindi', 'Japanese', 'Spanish', 'French']
                      .map((l) => DropdownMenuItem(value: l, child: Text(l)))
                      .toList(),
                  onChanged: (v) => setState(() => target = v ?? 'Telugu'),
                ),
                if (loading)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(),
                  ),
                if (output.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  SelectableText(output, style: const TextStyle(color: AppColors.cyanSoft)),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
            ElevatedButton(
              onPressed: () async {
                setState(() => loading = true);
                final res = await JarvisToolsService.instance
                    .translateDiplomatic(ctrl.text, target);
                setState(() {
                  output = res;
                  loading = false;
                });
              },
              child: Text(s.t('Translate', 'అనువదించు')),
            ),
          ],
        ),
      ),
    );
  }

  static Future<void> showOpticalSolver(BuildContext context, AppStrings s) async {
    final ctrl = TextEditingController();
    String mode = 'Math & Logic';
    String output = '';
    bool loading = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: AppColors.bgSurface,
          title: const Text('OPTICAL HUD SOLVER',
              style: TextStyle(color: AppColors.violet, fontSize: 15, fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: mode,
                  dropdownColor: AppColors.bgSurface,
                  items: ['Math & Logic', 'Code Debug', 'Document Triage', 'Hardware Circuit']
                      .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                      .toList(),
                  onChanged: (v) => setState(() => mode = v ?? mode),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: ctrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: s.t('Describe problem or question...', 'సమస్య లేదా ప్రశ్నను నమోదు చేయండి...'),
                  ),
                ),
                if (loading)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(),
                  ),
                if (output.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  SelectableText(output, style: const TextStyle(color: AppColors.textPrimary)),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
            ElevatedButton(
              onPressed: () async {
                setState(() => loading = true);
                final res = await JarvisToolsService.instance
                    .solveOpticalPrompt(ctrl.text, mode);
                setState(() {
                  output = res;
                  loading = false;
                });
              },
              child: Text(s.t('Solve', 'పరిష్కరించు')),
            ),
          ],
        ),
      ),
    );
  }

  static Future<void> showHermesEditor(BuildContext context, AppStrings s) async {
    final settings = SettingsService.instance;
    final soulCtrl = TextEditingController(text: settings.hermesSoulMd);
    final userCtrl = TextEditingController(text: settings.hermesUserMd);
    final agentCtrl = TextEditingController(text: settings.hermesAgentMd);

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgSurface,
        title: const Text('HERMES CONTEXT (SOUL / USER / AGENT)',
            style: TextStyle(color: AppColors.cyan, fontSize: 14, fontWeight: FontWeight.bold)),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('SOUL.md', style: TextStyle(color: AppColors.gold, fontSize: 12)),
                TextField(controller: soulCtrl, maxLines: 4),
                const SizedBox(height: 10),
                const Text('USER.md', style: TextStyle(color: AppColors.cyan, fontSize: 12)),
                TextField(controller: userCtrl, maxLines: 4),
                const SizedBox(height: 10),
                const Text('AGENT.md', style: TextStyle(color: AppColors.violet, fontSize: 12)),
                TextField(controller: agentCtrl, maxLines: 4),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await settings.resetHermesFiles();
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(s.t('Reset', 'రీసెట్')),
          ),
          ElevatedButton(
            onPressed: () async {
              await settings.setHermesFiles(
                soul: soulCtrl.text,
                user: userCtrl.text,
                agent: agentCtrl.text,
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(s.save),
          ),
        ],
      ),
    );
  }

  static Future<void> showMacroManager(BuildContext context, AppStrings s) async {
    final goalCtrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          final macros = SettingsService.instance.getMacros();
          final recording = TaskExecutor.instance.isRecordingMacro.value;
          return AlertDialog(
            backgroundColor: AppColors.bgSurface,
            title: const Text('AUTONOMOUS MACROS',
                style: TextStyle(color: AppColors.cyan, fontSize: 15, fontWeight: FontWeight.bold)),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: goalCtrl,
                      decoration: InputDecoration(
                        hintText: s.t('Macro name (e.g., Morning Check)', 'మాక్రో పేరు (ఉదా: మార్నింగ్ చెక్)'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: () async {
                        if (!recording) {
                          final ok = await TaskExecutor.instance.startMacroRecording();
                          setState(() {});
                          if (!ok && ctx.mounted) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(
                                content: Text(s.t('Enable Accessibility Service first.',
                                    'ముందు Accessibility Service ఆన్ చేయండి.')),
                              ),
                            );
                          }
                        } else {
                          final name = goalCtrl.text.trim().isEmpty
                              ? 'Custom Macro'
                              : goalCtrl.text.trim();
                          await TaskExecutor.instance.stopAndSaveMacro(name);
                          setState(() {});
                        }
                      },
                      icon: Icon(recording ? Icons.stop : Icons.fiber_manual_record),
                      label: Text(recording
                          ? s.t('Stop & Save Macro', 'ఆపి సేవ్ చెయ్')
                          : s.t('Start Macro Recording', 'రికార్డింగ్ ప్రారంభించు')),
                    ),
                    const Divider(),
                    if (macros.isEmpty)
                      Text(s.t('No saved macros yet.', 'ఇంకా మాక్రోస్ లేవు.'),
                          style: const TextStyle(color: AppColors.textSecondary))
                    else
                      ...macros.map((m) => ListTile(
                            dense: true,
                            title: Text(m.goal),
                            subtitle: Text('${m.steps.length} steps'),
                            trailing: IconButton(
                              icon: const Icon(Icons.play_arrow, color: AppColors.cyan),
                              onPressed: () {
                                Navigator.pop(ctx);
                                TaskExecutor.instance.replayMacro(m);
                              },
                            ),
                          )),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
            ],
          );
        },
      ),
    );
  }

  static Widget _kv(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
          Flexible(
            child: Text(
              v,
              textAlign: TextAlign.end,
              style: const TextStyle(
                  color: AppColors.textPrimary, fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
