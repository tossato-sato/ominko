import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'data/game_repository.dart';
import 'data/profile_repository.dart';
import 'screens/game_list_screen.dart';
import 'state/game_store.dart';
import 'state/profile_store.dart';
import 'state/settings_store.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => GameStore(LocalGameRepository())..load(),
        ),
        ChangeNotifierProvider(
          create: (_) => ProfileStore(LocalProfileRepository())..load(),
        ),
        ChangeNotifierProvider(create: (_) => SettingsStore()..load()),
      ],
      child: const GameBacklogApp(),
    ),
  );
}

class GameBacklogApp extends StatelessWidget {
  const GameBacklogApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Game Backlog',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: context.watch<SettingsStore>().themeMode,
      home: const GameListScreen(),
    );
  }
}
