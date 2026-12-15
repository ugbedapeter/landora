import 'app/app_config.dart';
import 'app/app_initializer.dart';
import 'app/landora_app.dart';

/// Admin console entry point.
///
///   flutter run -t lib/main_admin.dart -d chrome --dart-define-from-file=env.json
Future<void> main() => AppInitializer.run(
  config: const AppConfig(flavor: AppFlavor.admin),
  app: const LandoraAdminApp(),
);
