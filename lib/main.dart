import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'data/game_repository.dart';
import 'screens/game_list_screen.dart';
import 'state/game_store.dart';

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (_) => GameStore(LocalGameRepository())..load(),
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
      theme: ThemeData(
        colorSchemeSeed: Colors.deepPurple,
        brightness: Brightness.dark,
      ),
      home: const GameListScreen(),
    );
  }
}
