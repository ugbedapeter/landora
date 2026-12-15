import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/services/app_logger.dart';

/// Loading + error state for single-action forms. Prevents double submits
/// and turns any thrown error into a user-safe message.
mixin AsyncSubmitMixin<T extends StatefulWidget> on State<T> {
  bool isSubmitting = false;
  String? errorMessage;

  /// Runs [action] when [formKey] validates (if given). Returns true on success.
  Future<bool> submit(
    Future<void> Function() action, {
    GlobalKey<FormState>? formKey,
    void Function(Object error)? onError,
  }) async {
    if (isSubmitting) return false;
    if (formKey != null && !(formKey.currentState?.validate() ?? false)) {
      return false;
    }
    FocusScope.of(context).unfocus();

    setState(() {
      isSubmitting = true;
      errorMessage = null;
    });
    try {
      await action();
      return true;
    } catch (e, s) {
      if (e is! Failure) AppLogger.error('Form submission failed', e, s);
      if (mounted) setState(() => errorMessage = describeError(e));
      onError?.call(e);
      return false;
    } finally {
      if (mounted) setState(() => isSubmitting = false);
    }
  }
}
