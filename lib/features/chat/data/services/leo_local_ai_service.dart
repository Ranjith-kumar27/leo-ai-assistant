import 'package:leo_ai_assistant/core/result/result.dart';
import 'package:leo_ai_assistant/core/utils/date_formatter.dart';
import 'package:leo_ai_assistant/features/chat/data/services/action_intent_parser.dart';
import 'package:leo_ai_assistant/features/chat/domain/entities/assistant_action.dart';
import 'package:leo_ai_assistant/features/chat/domain/services/ai_assistant_service.dart';

/// Deterministic offline personal assistant engine so Leo works out-of-the-box
/// with zero API keys, full privacy, and instant local responsiveness.
final class LeoLocalAiService implements AiAssistantService {
  const LeoLocalAiService();

  static const String _label = 'Leo Local';

  @override
  Future<Result<AssistantReply>> generateReply({
    required String prompt,
    required AssistantContext context,
  }) async {
    final trimmed = prompt.trim();
    final lower = trimmed.toLowerCase();

    // 1. Explicit task / note creation intent
    final parsedAction = ActionIntentParser.parse(trimmed, now: context.now);
    if (parsedAction != null) {
      return Success<AssistantReply>(
        _replyForAction(parsedAction, context.now),
      );
    }

    // 2. Greeting
    if (_matchesGreeting(lower)) {
      final openCount = context.tasks.where((task) => !task.isCompleted).length;
      final greeting = DateFormatter.greetingForHour(context.now.hour);
      final taskLine = openCount == 0
          ? 'Your task list is clear right now.'
          : 'You currently have $openCount open task${openCount == 1 ? '' : 's'}.';
      return Success<AssistantReply>(
        AssistantReply(
          providerLabel: _label,
          text:
              '$greeting, ${context.userName}! I\'m Leo. $taskLine\n\n'
              'I can help you:\n'
              '• Create tasks ("Add a task to review PR tomorrow")\n'
              '• Save notes ("Save a note about launch checklist")\n'
              '• Summarize your tasks or notes\n'
              '• Plan a focused work session or solve quick math',
        ),
      );
    }

    // 3. Identity & capabilities
    if (lower.contains('who are you') ||
        lower.contains('what can you do') ||
        lower == 'help') {
      return const Success<AssistantReply>(
        AssistantReply(
          providerLabel: _label,
          text:
              'I\'m Leo, your AI-powered personal assistant.\n\n'
              'Right now I\'m running in **Leo Local** mode (private & offline). '
              'You can also connect **Google Gemini** or **OpenAI** in Settings '
              'with your own API key stored securely in Keychain / Keystore.\n\n'
              'Try asking:\n'
              '• "Remind me to send the client proposal tomorrow high priority"\n'
              '• "Summarize my open tasks"\n'
              '• "Plan a focused 2-hour deep work session"\n'
              '• "Calculate (45 * 12) + 80"',
        ),
      );
    }

    // 4. Task summary / prioritization
    if ((lower.contains('task') ||
            lower.contains('todo') ||
            lower.contains('priorit')) &&
        (lower.contains('summar') ||
            lower.contains('list') ||
            lower.contains('show') ||
            lower.contains('open') ||
            lower.contains('pending') ||
            lower.contains('what are my'))) {
      return Success<AssistantReply>(_summarizeTasks(context));
    }

    // 5. Note summary
    if (lower.contains('note') &&
        (lower.contains('summar') ||
            lower.contains('list') ||
            lower.contains('show') ||
            lower.contains('what are my'))) {
      return Success<AssistantReply>(_summarizeNotes(context));
    }

    // 6. Focus / deep work / day planning
    if (lower.contains('plan') ||
        lower.contains('deep work') ||
        lower.contains('focus session') ||
        lower.contains('schedule')) {
      return Success<AssistantReply>(_buildFocusPlan(trimmed, context));
    }

    // 7. Date & time queries
    if (lower.contains('what time') ||
        lower.contains('current time') ||
        lower.contains('today\'s date') ||
        lower.contains('what day is')) {
      final dateLabel = DateFormatter.formatRelativeDay(
        context.now,
        now: context.now,
      );
      final timeLabel = DateFormatter.formatTime(context.now);
      return Success<AssistantReply>(
        AssistantReply(
          providerLabel: _label,
          text:
              'It\'s $timeLabel ($dateLabel — ${context.now.year}-${_pad(context.now.month)}-${_pad(context.now.day)}).',
        ),
      );
    }

    // 8. Safe arithmetic evaluator
    final mathResult = _tryEvaluateMath(trimmed);
    if (mathResult != null) {
      return Success<AssistantReply>(
        AssistantReply(providerLabel: _label, text: 'Result: **$mathResult**'),
      );
    }

    // 9. Transparent general fallback
    return Success<AssistantReply>(
      AssistantReply(
        providerLabel: _label,
        text:
            'I received: "$trimmed"\n\n'
            'I\'m currently running in **Leo Local** offline mode, which specializes '
            'in tasks, notes, quick planning, summaries, and calculations.\n\n'
            'For open-ended reasoning, coding, and writing assistance, open '
            '**Settings → AI Provider** and connect Google Gemini or OpenAI with '
            'your encrypted API key.',
      ),
    );
  }

  AssistantReply _replyForAction(AssistantAction action, DateTime now) {
    return switch (action) {
      CreateTaskAction() => AssistantReply(
        providerLabel: _label,
        actions: <AssistantAction>[action],
        text:
            'Done! I added a task for you:\n'
            '• **${action.title}**\n'
            '• Priority: ${action.priority.label}'
            '${action.dueDate != null ? '\n• Due: ${DateFormatter.formatRelativeDay(action.dueDate!, now: now)}' : ''}\n\n'
            'You can view, prioritize, or complete it anytime in the Tasks tab.',
      ),
      CreateNoteAction() => AssistantReply(
        providerLabel: _label,
        actions: <AssistantAction>[action],
        text:
            'Saved to your Notes:\n'
            '• **${action.title}**\n'
            '${action.content != action.title ? '• "${action.content}"\n' : ''}'
            '\nOpen the Notes tab whenever you want to edit or pin it.',
      ),
    };
  }

  AssistantReply _summarizeTasks(AssistantContext context) {
    final openTasks = context.tasks.where((task) => !task.isCompleted).toList()
      ..sort((a, b) {
        final weightCmp = b.priority.sortWeight.compareTo(
          a.priority.sortWeight,
        );
        if (weightCmp != 0) return weightCmp;
        if (a.dueDate != null && b.dueDate != null) {
          return a.dueDate!.compareTo(b.dueDate!);
        }
        return a.dueDate != null ? -1 : 1;
      });

    final completedCount = context.tasks.length - openTasks.length;

    if (openTasks.isEmpty) {
      return AssistantReply(
        providerLabel: _label,
        text: completedCount == 0
            ? 'You don\'t have any tasks yet. Say "Add a task to ..." and I\'ll track it for you.'
            : 'All caught up! You\'ve completed $completedCount task${completedCount == 1 ? '' : 's'} with nothing pending.',
      );
    }

    final buffer = StringBuffer(
      'You have **${openTasks.length} open task${openTasks.length == 1 ? '' : 's'}** '
      '($completedCount completed):\n',
    );
    for (final task in openTasks.take(6)) {
      final due = task.dueDate != null
          ? ' · Due ${DateFormatter.formatRelativeDay(task.dueDate!, now: context.now)}'
          : '';
      buffer.writeln('• [${task.priority.label}] ${task.title}$due');
    }
    if (openTasks.length > 6) {
      buffer.writeln('• ...and ${openTasks.length - 6} more in Tasks.');
    }
    buffer.write('\nFocus on the top item first to build momentum.');

    return AssistantReply(providerLabel: _label, text: buffer.toString());
  }

  AssistantReply _summarizeNotes(AssistantContext context) {
    if (context.notes.isEmpty) {
      return const AssistantReply(
        providerLabel: _label,
        text: 'Your Notes library is empty. Try: "Save a note about my project ideas".',
      );
    }
    final sorted = [...context.notes]
      ..sort((a, b) {
        if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
        return b.updatedAt.compareTo(a.updatedAt);
      });

    final buffer = StringBuffer(
      'You have **${sorted.length} saved note${sorted.length == 1 ? '' : 's'}**:\n',
    );
    for (final note in sorted.take(5)) {
      final pin = note.isPinned ? '[Pinned] ' : '';
      buffer.writeln('• $pin${note.title}');
    }
    if (sorted.length > 5) {
      buffer.writeln('• ...and ${sorted.length - 5} more in Notes.');
    }
    return AssistantReply(providerLabel: _label, text: buffer.toString());
  }

  AssistantReply _buildFocusPlan(String prompt, AssistantContext context) {
    final topTask = context.tasks.where((task) => !task.isCompleted).toList()
      ..sort((a, b) => b.priority.sortWeight.compareTo(a.priority.sortWeight));
    final target = topTask.isNotEmpty
        ? topTask.first.title
        : 'your highest-impact task';

    return AssistantReply(
      providerLabel: _label,
      text:
          'Here is a clean 2-hour deep work blueprint for **$target**:\n\n'
          '• **00–10 min — Clarify**: Define one concrete "done" outcome and mute notifications.\n'
          '• **10–55 min — Deep Sprint 1**: Uninterrupted execution on the hardest step.\n'
          '• **55–65 min — Reset**: Stand up, hydrate, step away from screens.\n'
          '• **65–110 min — Deep Sprint 2**: Finish implementation, review details, verify edge cases.\n'
          '• **110–120 min — Wrap-up**: Log next steps as a note or follow-up task.\n\n'
          'Want me to add a task or save this plan as a note?',
    );
  }

  bool _matchesGreeting(String lower) {
    const greetings = <String>{
      'hi',
      'hello',
      'hey',
      'hi leo',
      'hello leo',
      'hey leo',
      'good morning',
      'good afternoon',
      'good evening',
    };
    return greetings.contains(lower.replaceAll(RegExp(r'[!.,?]+$'), '').trim());
  }

  String _pad(int value) => value.toString().padLeft(2, '0');

  /// Safe recursive-descent arithmetic parser supporting + - * / ( ).
  String? _tryEvaluateMath(String input) {
    final cleaned = input
        .replaceAll(
          RegExp(
            r'^(?:calculate|compute|eval|what\s+is|solve)\s+',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll('×', '*')
        .replaceAll('÷', '/')
        .replaceAll(RegExp(r'\?$'), '')
        .trim();

    if (!RegExp(r'^[0-9+\-*/().\s]+$').hasMatch(cleaned) ||
        !RegExp(r'[+\-*/]').hasMatch(cleaned)) {
      return null;
    }

    try {
      final parser = _MathParser(cleaned);
      final value = parser.parse();
      if (value.isNaN || value.isInfinite) return null;
      if (value == value.roundToDouble()) {
        return value.toInt().toString();
      }
      return value
          .toStringAsFixed(6)
          .replaceFirst(RegExp(r'0+$'), '')
          .replaceFirst(RegExp(r'\.$'), '');
    } catch (_) {
      return null;
    }
  }
}

final class _MathParser {
  _MathParser(String source) : _source = source.replaceAll(' ', '');

  final String _source;
  int _index = 0;

  double parse() {
    final value = _parseExpression();
    if (_index != _source.length) {
      throw const FormatException('Unexpected trailing characters');
    }
    return value;
  }

  double _parseExpression() {
    var result = _parseTerm();
    while (_index < _source.length) {
      final op = _source[_index];
      if (op == '+' || op == '-') {
        _index++;
        final rhs = _parseTerm();
        result = op == '+' ? result + rhs : result - rhs;
      } else {
        break;
      }
    }
    return result;
  }

  double _parseTerm() {
    var result = _parseFactor();
    while (_index < _source.length) {
      final op = _source[_index];
      if (op == '*' || op == '/') {
        _index++;
        final rhs = _parseFactor();
        if (op == '/' && rhs == 0) {
          throw const FormatException('Division by zero');
        }
        result = op == '*' ? result * rhs : result / rhs;
      } else {
        break;
      }
    }
    return result;
  }

  double _parseFactor() {
    if (_index >= _source.length) {
      throw const FormatException('Unexpected end of expression');
    }
    final ch = _source[_index];
    if (ch == '+') {
      _index++;
      return _parseFactor();
    }
    if (ch == '-') {
      _index++;
      return -_parseFactor();
    }
    if (ch == '(') {
      _index++;
      final value = _parseExpression();
      if (_index >= _source.length || _source[_index] != ')') {
        throw const FormatException('Unclosed parenthesis');
      }
      _index++;
      return value;
    }

    final start = _index;
    while (_index < _source.length &&
        (RegExp(r'[0-9.]').hasMatch(_source[_index]))) {
      _index++;
    }
    if (start == _index) {
      throw const FormatException('Expected number');
    }
    return double.parse(_source.substring(start, _index));
  }
}
