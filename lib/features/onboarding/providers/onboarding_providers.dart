import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/local_storage_service.dart';

final onboardingSeenProvider = NotifierProvider<OnboardingController, bool>(
  OnboardingController.new,
);

class OnboardingController extends Notifier<bool> {
  @override
  bool build() => ref.watch(localStorageProvider).onboardingSeen;

  Future<void> complete() async {
    state = true;
    await ref.read(localStorageProvider).setOnboardingSeen();
  }
}
