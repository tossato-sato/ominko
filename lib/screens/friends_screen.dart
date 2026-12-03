import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/friends_repository.dart';
import '../state/chat_store.dart';
import '../state/friends_store.dart';
import '../theme/app_theme.dart';
import '../widgets/form_fields.dart';
import '../widgets/profile_avatar.dart';
import 'chat_screen.dart';
import 'friend_profile_screen.dart';

/// Amigos: busca por @apelido, pedidos recebidos/enviados e lista.
class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  List<PublicProfile>? _results; // null = sem busca ativa
  bool _searching = false;
  String? _searchError;
  int _searchId = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<FriendsStore>().refresh(),
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearchChanged(String text) {
    _debounce?.cancel();
    if (text.trim().replaceFirst('@', '').isEmpty) {
      setState(() {
        _results = null;
        _searching = false;
        _searchError = null;
      });
      return;
    }
    _debounce = Timer(
      const Duration(milliseconds: 350),
      () => _runSearch(text),
    );
  }

  Future<void> _runSearch(String text) async {
    final id = ++_searchId;
    setState(() => _searching = true);
    try {
      final results = await context.read<FriendsStore>().repo!.search(text);
      if (!mounted || id != _searchId) return;
      setState(() {
        _results = results;
        _searchError = null;
      });
    } catch (e) {
      debugPrint('Falha na busca de pessoas: $e');
      if (!mounted || id != _searchId) return;
      setState(() => _searchError = 'Não foi possível buscar agora.');
    } finally {
      if (mounted && id == _searchId) setState(() => _searching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final store = context.watch<FriendsStore>();
    final lists = store.lists;

    return Scaffold(
      appBar: AppBar(title: const Text('Amigos')),
      body: RefreshIndicator(
        onRefresh: store.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            TextField(
              controller: _search,
              onChanged: _onSearchChanged,
              autocorrect: false,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Buscar pelo @apelido',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _search.clear();
                          _onSearchChanged('');
                        },
                      ),
              ),
            ),
            const SizedBox(height: 20),
            if (_results != null || _searching || _searchError != null)
              ..._buildSearchResults(p, store)
            else ...[
              if (store.error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(
                    store.error!,
                    style: TextStyle(color: p.textMuted),
                  ),
                ),
              if (lists.incoming.isNotEmpty) ...[
                const FormSectionTitle('Pedidos recebidos'),
                _PeopleCard(people: lists.incoming),
                const SizedBox(height: 24),
              ],
              const FormSectionTitle('Seus amigos'),
              if (store.loading && lists.friends.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (lists.friends.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'Você ainda não tem amigos aqui. Busque alguém pelo '
                    '@apelido para enviar um pedido.',
                    style: TextStyle(color: p.textMuted, height: 1.4),
                  ),
                )
              else
                _PeopleCard(people: lists.friends),
              if (lists.outgoing.isNotEmpty) ...[
                const SizedBox(height: 24),
                const FormSectionTitle('Pedidos enviados'),
                _PeopleCard(people: lists.outgoing),
              ],
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _buildSearchResults(AppPalette p, FriendsStore store) {
    if (_searching && _results == null) {
      return const [
        Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    if (_searchError != null) {
      return [Text(_searchError!, style: TextStyle(color: p.textMuted))];
    }
    final results = _results ?? [];
    if (results.isEmpty) {
      return [
        Text(
          'Ninguém encontrado com esse apelido.',
          style: TextStyle(color: p.textMuted),
        ),
      ];
    }
    return [const FormSectionTitle('Resultados'), _PeopleCard(people: results)];
  }
}

/// Lista de pessoas num cartão, cada uma com o botão certo para a situação.
class _PeopleCard extends StatelessWidget {
  const _PeopleCard({required this.people});
  final List<PublicProfile> people;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Card(
      child: Column(
        children: [
          for (var i = 0; i < people.length; i++) ...[
            if (i > 0) Divider(height: 1, indent: 72, color: p.border),
            PersonTile(person: people[i]),
          ],
        ],
      ),
    );
  }
}

/// Abre a conversa com um amigo; mostra as mensagens não lidas.
class _ChatButton extends StatelessWidget {
  const _ChatButton({required this.person});
  final PublicProfile person;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final unread = context.watch<ChatStore>().unreadFrom(person.id);
    return IconButton(
      tooltip: 'Mensagem',
      visualDensity: VisualDensity.compact,
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => ChatScreen(person: person)),
      ),
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text(unread > 9 ? '9+' : '$unread'),
        backgroundColor: p.accent,
        child: Icon(Icons.chat_bubble_outline, size: 20, color: p.accent),
      ),
    );
  }
}

/// Uma pessoa: foto, nome, @apelido e ação (adicionar/aceitar/...).
class PersonTile extends StatelessWidget {
  const PersonTile({super.key, required this.person});
  final PublicProfile person;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final profile = person.profile;
    final state = context.watch<FriendsStore>().stateOf(person.id);

    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
      leading: ProfileAvatar(
        initials: profile.initials,
        photoPath: profile.photoPath,
        borderColor: profile.borderColor == null
            ? null
            : Color(profile.borderColor!),
        borderItem: profile.borderItem,
        size: 44,
      ),
      title: Row(
        children: [
          Flexible(
            child: Text(
              profile.displayName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontWeight: FontWeight.w600, color: p.text),
            ),
          ),
          if (state == FriendState.friends) _ChatButton(person: person),
        ],
      ),
      subtitle: Text(
        '@${profile.nickname}',
        style: TextStyle(color: p.textMuted),
      ),
      trailing: FriendActionButton(person: person, state: state, compact: true),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => FriendProfileScreen(person: person)),
      ),
    );
  }
}

/// Botão de ação conforme a situação da amizade.
class FriendActionButton extends StatefulWidget {
  const FriendActionButton({
    super.key,
    required this.person,
    required this.state,
    this.compact = false,
  });

  final PublicProfile person;
  final FriendState state;
  final bool compact;

  @override
  State<FriendActionButton> createState() => _FriendActionButtonState();
}

class _FriendActionButtonState extends State<FriendActionButton> {
  bool _busy = false;

  Future<void> _run(Future<void> Function(FriendsStore) action) async {
    setState(() => _busy = true);
    try {
      await action(context.read<FriendsStore>());
    } catch (e) {
      debugPrint('Falha na ação de amizade: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não deu certo. Tente de novo.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmRemove() async {
    final name = widget.person.profile.displayName;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text('Desfazer amizade com $name?'),
        content: const Text('Vocês deixam de ver os jogos um do outro.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Desfazer'),
          ),
        ],
      ),
    );
    if (ok == true) await _run((s) => s.remove(widget.person.id));
  }

  @override
  Widget build(BuildContext context) {
    if (_busy) {
      return const SizedBox(
        width: 40,
        height: 40,
        child: Padding(
          padding: EdgeInsets.all(10),
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    final id = widget.person.id;
    final dense = widget.compact
        ? const VisualDensity(horizontal: -2, vertical: -2)
        : null;

    switch (widget.state) {
      case FriendState.none:
        return FilledButton.icon(
          style: FilledButton.styleFrom(visualDensity: dense),
          onPressed: () => _run((s) => s.sendRequest(id)),
          icon: const Icon(Icons.person_add_alt_1, size: 18),
          label: const Text('Adicionar'),
        );
      case FriendState.outgoing:
        return FilledButton.tonal(
          style: FilledButton.styleFrom(visualDensity: dense),
          onPressed: () => _run((s) => s.remove(id)),
          child: const Text('Cancelar pedido'),
        );
      case FriendState.incoming:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton.filledTonal(
              tooltip: 'Recusar',
              onPressed: () => _run((s) => s.remove(id)),
              icon: const Icon(Icons.close),
            ),
            const SizedBox(width: 4),
            IconButton.filled(
              tooltip: 'Aceitar',
              onPressed: () => _run((s) => s.accept(id)),
              icon: const Icon(Icons.check),
            ),
          ],
        );
      case FriendState.friends:
        if (widget.compact) {
          return Icon(
            Icons.chevron_right,
            color: AppPalette.of(context).textMuted,
          );
        }
        return FilledButton.tonalIcon(
          onPressed: _confirmRemove,
          icon: const Icon(Icons.person_remove_outlined, size: 18),
          label: const Text('Desfazer amizade'),
        );
    }
  }
}
