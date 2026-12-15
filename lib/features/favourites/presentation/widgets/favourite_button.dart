import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../authentication/providers/auth_providers.dart';
import '../../providers/favourites_providers.dart';

/// Saves or unsaves [propertyId]. Guests are prompted to sign in.
Future<void> toggleFavourite(
  BuildContext context,
  WidgetRef ref,
  String propertyId,
) async {
  if (ref.read(currentUserProvider) == null) {
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Sign in to save properties you love.'),
          action: SnackBarAction(
            label: 'Sign in',
            textColor: AppColors.accentGold,
            onPressed: () => context.goNamed(RouteNames.login),
          ),
        ),
      );
    return;
  }
  try {
    await ref.read(favouritesProvider.notifier).toggle(propertyId);
  } catch (e) {
    if (context.mounted) context.showSnack(describeError(e));
  }
}

/// Whether [propertyId] is in the signed-in user's saved list.
bool watchIsSaved(WidgetRef ref, String propertyId) => ref.watch(
  favouritesProvider.select((s) => s.value?.contains(propertyId) ?? false),
);

/// Heart toggle shown over property photos. Guests are prompted to sign in.
class FavouriteButton extends ConsumerWidget {
  const FavouriteButton({super.key, required this.propertyId, this.size = 36});

  final String propertyId;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(
      favouritesProvider.select((s) => s.value?.contains(propertyId) ?? false),
    );

    Future<void> onTap() => toggleFavourite(context, ref, propertyId);

    return Semantics(
      button: true,
      toggled: saved,
      label: saved ? 'Remove from saved' : 'Save property',
      child: Material(
        color: AppColors.surface.withValues(alpha: 0.94),
        shape: const CircleBorder(),
        elevation: 0,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox.square(
            dimension: size,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, a) =>
                  ScaleTransition(scale: a, child: child),
              child: Icon(
                saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                key: ValueKey(saved),
                size: size * 0.5,
                color: saved
                    ? const Color(0xFFD64545)
                    : (context.isDark
                          ? AppColors.primaryDeep
                          : AppColors.textPrimary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
