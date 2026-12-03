import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/game_repository.dart';
import '../data/legacy_data.dart';
import '../data/profile_migration.dart';
import '../data/profile_repository.dart';
import '../data/supabase_game_repository.dart';
import '../data/supabase_profile_repository.dart';
import '../state/auth_store.dart';
import '../state/chat_store.dart';
import '../state/friends_store.dart';
import '../state/game_store.dart';
import '../state/notifications_store.dart';
import '../state/points_store.dart';
import '../state/profile_store.dart';
import 'game_list_screen.dart';
import 'login_screen.dart';

/// Decide a primeira tela: login (sem conta) ou o app (logado / modo local).
/// Ao entrar, migra o perfil antigo do aparelho (uma vez) e carrega o perfil.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  String? _loadedFor; // id do usuário cujo perfil já foi carregado
  bool _preparing = false;
  String? _error;

  Future<void> _prepare(AuthStore auth) async {
    final profiles = context.read<ProfileStore>();
    final games = context.read<GameStore>();
    final friends = context.read<FriendsStore>();
    final points = context.read<PointsStore>();
    final notifications = context.read<NotificationsStore>();
    final chat = context.read<ChatStore>();
    final userId = auth.user?.id ?? 'local';
    if (_loadedFor == userId || _preparing) return;

    setState(() {
      _preparing = true;
      _error = null;
    });
    try {
      if (auth.isSignedIn) {
        // A primeira conta a entrar neste aparelho fica com os dados antigos.
        await LegacyData.claim(userId);
        try {
          await ProfileMigration(
            local: LocalProfileRepository(),
            remote: SupabaseProfileRepository(Supabase.instance.client),
          ).runIfNeeded(userId);
        } catch (e, st) {
          // A migração não pode impedir a entrada: tenta de novo no próximo login.
          debugPrint('Falha ao migrar o perfil local: $e\n$st');
        }
      }
      await profiles.load();
      // Pedidos de amizade (para o aviso na tela inicial). Sem bloquear.
      if (auth.isSignedIn) {
        friends.refresh();
        // +10 pontos do dia (o servidor só dá uma vez por dia).
        points.checkin();
        // Sininho em tempo real; pedido novo também atualiza os amigos.
        notifications.onIncoming = friends.refresh;
        notifications.start();
        // Mensagens dos amigos em tempo real (aviso na tela inicial).
        chat.start();
      }
      // Cada conta tem a sua lista de jogos, na nuvem com cópia no
      // aparelho (modo local: só a lista antiga do aparelho).
      await games.switchTo(
        auth.isSignedIn
            ? SupabaseGameRepository(Supabase.instance.client, userId: userId)
            : LocalGameRepository(),
      );
      _loadedFor = userId;
    } catch (e, st) {
      debugPrint('Falha ao carregar o perfil: $e\n$st');
      _error = 'Não foi possível carregar seu perfil.\n\n$e';
    } finally {
      if (mounted) setState(() => _preparing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthStore>();

    if (auth.cloudEnabled && !auth.isSignedIn) {
      // Saiu da conta: limpa o perfil para o próximo login.
      if (_loadedFor != null) {
        _loadedFor = null;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          context.read<ProfileStore>().reset();
          context.read<FriendsStore>().reset();
          context.read<PointsStore>().reset();
          context.read<NotificationsStore>().reset();
          context.read<ChatStore>().reset();
        });
      }
      return const LoginScreen();
    }

    final userId = auth.user?.id ?? 'local';
    if (_loadedFor != userId) {
      if (!_preparing && _error == null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _prepare(auth));
      }
      return Scaffold(
        body: Center(
          child: _error == null
              ? const CircularProgressIndicator()
              : Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () {
                          setState(() => _error = null);
                          _prepare(auth);
                        },
                        child: const Text('Tentar de novo'),
                      ),
                    ],
                  ),
                ),
        ),
      );
    }

    return const GameListScreen();
  }
}
