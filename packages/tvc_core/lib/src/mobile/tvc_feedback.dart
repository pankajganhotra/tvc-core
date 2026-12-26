import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Plain-words text for any error. Never returns the exception itself (TVC-292).
String tvcFriendlyError(Object? error, {String? action}) {
  final raw = '$error'.toLowerCase();
  final what = action ?? 'save that';
  if (error is TimeoutException || raw.contains('network') || raw.contains('unavailable') || raw.contains('socket')) {
    return "Couldn't $what. Check your connection and try again.";
  }
  if (raw.contains('permission') || raw.contains('unauthenticated')) {
    return "Couldn't $what. Sign in again and retry.";
  }
  return "Couldn't $what. Please try again.";
}

/// Snack bars that say how an action went. Use one per action that changes something.
abstract final class TvcFeedback {
  static void _show(BuildContext context, SnackBar bar) {
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(bar);
  }

  /// "Saved", "Expense deleted". Pass [onUndo] where the action can be undone.
  static void done(BuildContext context, String message, {VoidCallback? onUndo, String undoLabel = 'Undo'}) {
    _show(
      context,
      SnackBar(
        content: Text(message),
        duration: Duration(seconds: onUndo == null ? 3 : 6),
        action: onUndo == null ? null : SnackBarAction(label: undoLabel, onPressed: onUndo),
      ),
    );
  }

  /// A failure in plain words; [onRetry] adds a Retry button. The raw [error] is only logged.
  static void failed(BuildContext context, Object? error, {String? action, VoidCallback? onRetry}) {
    debugPrint('TvcFeedback.failed($action): $error');
    _show(
      context,
      SnackBar(
        content: Text(tvcFriendlyError(error, action: action)),
        duration: const Duration(seconds: 6),
        action: onRetry == null ? null : SnackBarAction(label: 'Retry', onPressed: onRetry),
      ),
    );
  }

  /// Runs [task]; says [success] when it works, a plain failure when it throws.
  /// Returns true on success. Safe if the widget was disposed meanwhile.
  static Future<bool> run(
    BuildContext context,
    Future<void> Function() task, {
    required String success,
    String? action,
    VoidCallback? onUndo,
  }) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      await task();
    } catch (e) {
      debugPrint('TvcFeedback.run($action): $e');
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(tvcFriendlyError(e, action: action)), duration: const Duration(seconds: 6)));
      return false;
    }
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(success),
        duration: Duration(seconds: onUndo == null ? 3 : 6),
        action: onUndo == null ? null : SnackBarAction(label: 'Undo', onPressed: onUndo),
      ));
    return true;
  }
}

/// One rule: returns the mistake in plain words, or null when fine.
typedef TvcRule = String? Function(String value);

abstract final class TvcRules {
  static TvcRule required(String message) => (v) => v.trim().isEmpty ? message : null;

  /// A positive number, commas allowed.
  static TvcRule amount({String empty = 'Enter an amount', String wrong = 'Enter an amount above 0, like 250'}) => (v) {
        final t = v.trim().replaceAll(',', '');
        if (t.isEmpty) return empty;
        final n = double.tryParse(t);
        return (n == null || n <= 0) ? wrong : null;
      };

  static TvcRule email({String empty = 'Enter your email', String wrong = 'That email looks wrong. Use name@example.com'}) => (v) {
        final t = v.trim();
        if (t.isEmpty) return empty;
        return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$').hasMatch(t) ? null : wrong;
      };
}

/// A field with a rule. Shows its mistake when focus leaves it, and again on [TvcForm.validate].
class TvcFormField {
  TvcFormField(this.rule, {String initial = ''})
      : controller = TextEditingController(text: initial),
        focus = FocusNode();

  final TvcRule rule;
  final TextEditingController controller;
  final FocusNode focus;
  final error = ValueNotifier<String?>(null);

  /// True once the person has touched it; mistakes then clear as soon as they are fixed.
  bool _touched = false;

  void _attach() {
    focus.addListener(() {
      if (!focus.hasFocus) {
        _touched = true;
        error.value = rule(controller.text);
      }
    });
    controller.addListener(() {
      if (_touched) error.value = rule(controller.text);
    });
  }

  void dispose() {
    controller.dispose();
    focus.dispose();
    error.dispose();
  }
}

/// Group of [TvcFormField]s. Nothing typed is ever cleared by it.
/// Bind each field with `TvcTextField(controller: f.controller, focusNode: f.focus, errorText: error)`
/// inside a `ValueListenableBuilder(valueListenable: f.error, ...)`.
class TvcForm {
  TvcForm(this.fields) {
    for (final f in fields) {
      f._attach();
    }
  }

  final List<TvcFormField> fields;

  /// Checks every field; shows all mistakes and puts the cursor in the first wrong one.
  bool validate() {
    TvcFormField? first;
    for (final f in fields) {
      f._touched = true;
      f.error.value = f.rule(f.controller.text);
      first ??= f.error.value == null ? null : f;
    }
    first?.focus.requestFocus();
    return first == null;
  }

  /// What a disabled Save button should say: the first mistake, or null when all is fine.
  String? get firstMistake {
    for (final f in fields) {
      final e = f.rule(f.controller.text);
      if (e != null) return e;
    }
    return null;
  }

  void dispose() {
    for (final f in fields) {
      f.dispose();
    }
  }
}
