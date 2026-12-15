import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/app_user.dart';
import '../../providers/auth_providers.dart';

/// Returns the signed-in user, or shows a "sign in to continue" message
/// (returning the user here afterwards) and returns null.
AppUser? requireSignIn(BuildContext context, WidgetRef ref, String reason) {
  final user = ref.read(currentUserProvider);
  if (user != null) return user;
  final from = GoRouterState.of(context).uri.toString();
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(reason),
        action: SnackBarAction(
          label: 'Sign in',
          textColor: AppColors.accentGold,
          onPressed: () => context.goNamed(
            RouteNames.login,
            queryParameters: {'from': from},
          ),
        ),
      ),
    );
  return null;
}
