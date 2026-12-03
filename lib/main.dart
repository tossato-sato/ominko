import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'data/chat_repository.dart';
import 'data/feed_repository.dart';
import 'data/friends_repository.dart';
import 'data/game_repository.dart';
import 'data/points_repository.dart';
import 'data/profile_repository.dart';
import 'data/supabase_config.dart';
import 'data/supabase_profile_repository.dart';
import 'screens/auth_gate.dart';
import 'state/auth_store.dart';
import 'state/chat_store.dart';
import 'state/friends_store.dart';
import 'state/game_store.dart';
import 'state/notifications_store.dart';
import 'state/points_store.dart';
import 'state/profile_store.dart';
import 'state/settings_store.dart';
import 'models/shop.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Com as chaves do Supabase: conta + perfil na nuvem.
  // Sem elas: modo local (tudo só no aparelho, sem login).
  final ProfileRepository profileRepo;
  FriendsRepository? friendsRepo;
  PointsRepository? pointsRepo;
  FeedRepository? feedRepo;
  ChatRepository? chatRepo;
  if (SupabaseConfig.isConfigured) {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.publishableKey,
    );
    profileRepo = SupabaseProfileRepository(Supabase.instance.client);
    friendsRepo = FriendsRepository(Supabase.instance.client);
    pointsRepo = PointsRepository(Supabase.instance.client);
    feedRepo = FeedRepository(Supabase.instance.client);
    chatRepo = ChatRepository(Supabase.instance.client);
  } else {
    profileRepo = LocalProfileRepository();
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthStore()),
        // Os jogos também são carregados pelo AuthGate (lista de cada conta).
        ChangeNotifierProvider(create: (_) => GameStore(LocalGameRepository())),
        // O perfil é carregado pelo AuthGate (depende de quem está logado).
        ChangeNotifierProvider(create: (_) => ProfileStore(profileRepo)),
        ChangeNotifierProvider(create: (_) => FriendsStore(friendsRepo)),
        ChangeNotifierProvider(create: (_) => PointsStore(pointsRepo)),
        ChangeNotifierProvider(create: (_) => NotificationsStore(feedRepo)),
        ChangeNotifierProvider(create: (_) => ChatStore(chatRepo)),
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
    // Tema da loja troca tudo, inclusive o destaque. Sem tema: paleta
    // padrão com a cor de destaque comprada (padrão: vermelho).
    final profile = context.watch<ProfileStore>().profile;
    final style = ShopVisuals.theme(profile.themeItem);
    final accent = style == null ? ShopVisuals.accent(profile.accentItem) : null;
    return MaterialApp(
      title: 'Ominko',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(accent: accent, style: style),
      darkTheme: AppTheme.dark(accent: accent, style: style),
      themeMode: context.watch<SettingsStore>().themeMode,
      // Português do Brasil em textos do sistema (copiar/colar, datas, etc.).
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const AuthGate(),
    );
  }
}
