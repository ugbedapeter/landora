import 'package:material_ui/material_ui.dart';

import '../../shared/extensions/context_extensions.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import 'adaptive.dart';
import 'motion.dart';

/// Asks the user to confirm signing out. Resolves to true only when they
/// tap "Sign out"; dismissing the dialog counts as cancel.
Future<bool> confirmSignOut(BuildContext context) async {
  if (useCupertino(context)) {
    return showConfirmDialog(
      context,
      title: 'Sign out of Landora?',
      message:
          'You’ll need to sign in again to message agents, see your saved '
          'homes and manage bookings.',
      confirmLabel: 'Sign out',
      destructive: true,
      confirmKey: const Key('confirm-sign-out'),
      cancelKey: const Key('cancel-sign-out'),
    );
  }
  final still = reduceMotion(context);
  final ok = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Cancel sign out',
    barrierColor: Colors.black.withValues(alpha: 0.45),
    transitionDuration: still
        ? Duration.zero
        : const Duration(milliseconds: 320),
    pageBuilder: (_, _, _) => const _SignOutDialog(),
    transitionBuilder: (_, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween(begin: 0.9, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
  return ok ?? false;
}

class _SignOutDialog extends StatelessWidget {
  const _SignOutDialog();

  @override
  Widget build(BuildContext context) {
    final danger = context.colors.error;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Material(
            color: context.colors.surface,
            borderRadius: AppRadius.brXl,
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.xl,
                AppSpacing.xl,
                AppSpacing.lg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Reveal(
                    scale: 0.6,
                    offset: Offset.zero,
                    delay: const Duration(milliseconds: 80),
                    duration: const Duration(milliseconds: 420),
                    curve: Curves.easeOutBack,
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: danger.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.logout_rounded,
                        color: danger,
                        size: 28,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Sign out of Landora?',
                    textAlign: TextAlign.center,
                    style: context.text.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'You’ll need to sign in again to message agents, see your saved homes and manage bookings.',
                    textAlign: TextAlign.center,
                    style: context.text.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          key: const Key('cancel-sign-out'),
                          onPressed: () => Navigator.pop(context, false),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            shape: const StadiumBorder(),
                          ),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: FilledButton(
                          key: const Key('confirm-sign-out'),
                          onPressed: () => Navigator.pop(context, true),
                          style: FilledButton.styleFrom(
                            backgroundColor: danger,
                            foregroundColor: context.colors.onError,
                            minimumSize: const Size(0, 48),
                            shape: const StadiumBorder(),
                          ),
                          child: const Text('Sign out'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
