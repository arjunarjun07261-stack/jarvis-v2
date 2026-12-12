class ScreenNode {
  final String text;
  final String contentDesc;
  final String className;
  final String viewId;
  final bool clickable;
  final bool editable;
  final bool scrollable;
  final int left;
  final int top;
  final int right;
  final int bottom;

  const ScreenNode({
    required this.text,
    required this.contentDesc,
    required this.className,
    required this.viewId,
    required this.clickable,
    required this.editable,
    required this.scrollable,
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  int get centerX => (left + right) ~/ 2;
  int get centerY => (top + bottom) ~/ 2;

  factory ScreenNode.fromJson(Map<String, dynamic> json) {
    return ScreenNode(
      text: (json['text'] ?? '').toString(),
      contentDesc: (json['contentDesc'] ?? '').toString(),
      className: (json['className'] ?? '').toString(),
      viewId: (json['viewId'] ?? '').toString(),
      clickable: json['clickable'] == true,
      editable: json['editable'] == true,
      scrollable: json['scrollable'] == true,
      left: (json['left'] as num?)?.toInt() ?? 0,
      top: (json['top'] as num?)?.toInt() ?? 0,
      right: (json['right'] as num?)?.toInt() ?? 0,
      bottom: (json['bottom'] as num?)?.toInt() ?? 0,
    );
  }

  String toCompactString() {
    final label = text.isNotEmpty
        ? text
        : (contentDesc.isNotEmpty ? contentDesc : viewId.split('/').last);
    final flags = <String>[
      if (clickable) 'click',
      if (editable) 'input',
      if (scrollable) 'scroll',
    ].join(',');
    return '[$label]($centerX,$centerY${flags.isNotEmpty ? '|$flags' : ''})';
  }
}

class MacroStep {
  final String action;
  final int? x;
  final int? y;
  final String? text;
  final int delayMs;

  const MacroStep({
    required this.action,
    this.x,
    this.y,
    this.text,
    this.delayMs = 500,
  });

  Map<String, dynamic> toJson() => {
        'action': action,
        if (x != null) 'x': x,
        if (y != null) 'y': y,
        if (text != null) 'text': text,
        'delayMs': delayMs,
      };

  factory MacroStep.fromJson(Map<String, dynamic> json) => MacroStep(
        action: (json['action'] ?? 'tap').toString(),
        x: (json['x'] as num?)?.toInt(),
        y: (json['y'] as num?)?.toInt(),
        text: json['text']?.toString(),
        delayMs: (json['delayMs'] as num?)?.toInt() ?? 500,
      );
}

class MacroSkill {
  final String id;
  final String goal;
  final List<MacroStep> steps;
  final DateTime createdAt;

  const MacroSkill({
    required this.id,
    required this.goal,
    required this.steps,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'goal': goal,
        'steps': steps.map((s) => s.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory MacroSkill.fromJson(Map<String, dynamic> json) => MacroSkill(
        id: (json['id'] ?? '').toString(),
        goal: (json['goal'] ?? 'Macro').toString(),
        steps: ((json['steps'] as List?) ?? [])
            .map((e) => MacroStep.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ?? DateTime.now(),
      );
}

class TaskStep {
  final int stepNumber;
  final String action;
  final String detail;
  final bool success;

  const TaskStep({
    required this.stepNumber,
    required this.action,
    required this.detail,
    required this.success,
  });
}
