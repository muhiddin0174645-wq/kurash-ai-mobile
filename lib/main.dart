import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/config/app_config.dart';
import 'core/config/server_config_store.dart';
import 'screens/home_screen.dart';
import 'services/api_client.dart';
import 'services/project_store.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final configStore = ServerConfigStore();
  ServerConfig initialConfig = const ServerConfig(
    baseUrl: AppConfig.apiBaseUrl,
    apiKey: AppConfig.apiKey,
  );
  try {
    initialConfig = await configStore.load();
  } catch (_) {
    // Fallback to compile-time defaults if secure storage is unavailable on first boot.
  }

  final api = ApiClient(
    baseUrl: initialConfig.baseUrl,
    apiKey: initialConfig.apiKey,
  );

  runApp(
    ChangeNotifierProvider(
      create: (_) => ProjectStore(api: api),
      child: const KurashAiApp(),
    ),
  );
}

class KurashAiApp extends StatelessWidget {
  const KurashAiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kurash AI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const HomeScreen(),
    );
  }
}
