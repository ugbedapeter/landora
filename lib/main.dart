import 'app/app_config.dart';
import 'app/app_initializer.dart';
import 'app/landora_app.dart';

/// Customer & agent marketplace entry point.
///
///   flutter run --dart-define-from-file=env.json
Future<void> main() => AppInitializer.run(
  config: const AppConfig(flavor: AppFlavor.customer),
  app: const LandoraApp(),
);
