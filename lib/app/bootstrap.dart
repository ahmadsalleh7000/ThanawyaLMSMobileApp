import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/config/app_config.dart';
import '../features/settings/data/local_preferences_repository.dart';
import '../features/settings/presentation/preferences_controller.dart';
import 'dependencies.dart';
import 'tebyan_app.dart';

void bootstrap() {
  WidgetsFlutterBinding.ensureInitialized();
  final config = AppConfig.fromEnvironment();
  runApp(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(config),
        preferencesRepositoryProvider.overrideWithValue(
          LocalPreferencesRepository(SharedPreferencesAsync()),
        ),
      ],
      child: const TebyanApp(),
    ),
  );
}
