import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/rawg_api.dart';
import '../models/game.dart';
import '../state/game_store.dart';
import '../theme/app_theme.dart';
import '../widgets/game_card.dart';
import '../widgets/form_fields.dart';
import '../widgets/game_cover.dart';

/// Tela de cadastro/edição de jogo, com sugestões e capa vindas da RAWG.
class GameFormScreen extends StatefulWidget {
  const GameFormScreen({super.key, this.game});
  final Game? game;

  /// Valor devolvido pelo Navigator quando o jogo é excluído.
  static const deleted = 'deleted';

  @override
  State<GameFormScreen> createState() => _GameFormScreenState();
}

class _GameFormScreenState extends State<GameFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _api = RawgApi();
  late final _title = TextEditingController(text: widget.game?.title);
  late final _platform = TextEditingController(text: widget.game?.platform);
  late final _notes = TextEditingController(text: widget.game?.notes);
  late GameStatus _status = widget.game?.status ?? GameStatus.backlog;
  late int? _rating = widget.game?.rating;

  // Dados vindos da RAWG.
  late String? _coverUrl = widget.game?.coverUrl;
  late int? _rawgId = widget.game?.rawgId;
  List<String> _platformOptions = const [];

  // Busca.
  Timer? _debounce;
  int _searchId = 0;
  bool _searching = false;
  String? _searchError;
  List<GameSuggestion> _suggestions = const [];

  @override
  void dispose() {
    _debounce?.cancel();
    _title.dispose();
    _platform.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _onTitleChanged(String text) {
    _debounce?.cancel();
    if (text.trim().length < 2) {
      setState(() {
        _suggestions = const [];
        _searching = false;
        _searchError = null;
      });
      return;
    }
    // Espera o usuário parar de digitar antes de buscar.
    _debounce = Timer(const Duration(milliseconds: 400), () => _search(text));
  }

  Future<void> _search(String text) async {
    final id = ++_searchId;
    setState(() {
      _searching = true;
      _searchError = null;
    });
    try {
      final results = await _api.search(text);
      if (!mounted || id != _searchId) return; // resposta antiga, ignora
      setState(() {
        _suggestions = results;
        _searching = false;
      });
    } catch (_) {
      if (!mounted || id != _searchId) return;
      setState(() {
        _suggestions = const [];
        _searching = false;
        _searchError = 'Não foi possível buscar sugestões agora.';
      });
    }
  }

  void _choose(GameSuggestion s) {
    FocusScope.of(context).unfocus();
    _debounce?.cancel();
    _searchId++; // descarta buscas em andamento
    setState(() {
      _title.text = s.name;
      _coverUrl = s.imageUrl;
      _rawgId = s.id;
      _platformOptions = s.platforms;
      _suggestions = const [];
      _searching = false;
      // Se só existe uma plataforma, já preenche.
      if (s.platforms.length == 1 && _platform.text.trim().isEmpty) {
        _platform.text = s.platforms.first;
      }
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final game = Game(
      id: widget.game?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      title: _title.text.trim(),
      platform: _platform.text.trim(),
      status: _status,
      rating: _rating,
      notes: _notes.text.trim(),
      coverUrl: _coverUrl,
      rawgId: _rawgId,
      createdAt: widget.game?.createdAt,
    );
    await context.read<GameStore>().upsert(game);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.game == null ? 'Novo jogo' : 'Editar jogo'),
        actions: [
          if (widget.game != null)
            IconButton(
              tooltip: 'Excluir',
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                final deleted = await confirmDeleteGame(context, widget.game!);
                if (deleted && context.mounted) {
                  Navigator.of(context).pop(GameFormScreen.deleted);
                }
              },
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            if (_coverUrl != null) ...[
              Stack(
                children: [
                  GameCover(
                    url: _coverUrl,
                    width: double.infinity,
                    height: 190,
                    radius: AppTheme.radius,
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: IconButton.filled(
                      tooltip: 'Remover capa',
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black54,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(() {
                        _coverUrl = null;
                        _rawgId = null;
                      }),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
            LabeledField(
              label: 'Título',
              trailing: RawgApi.isConfigured ? const _RawgCredit() : null,
              child: TextFormField(
                controller: _title,
                onChanged: _onTitleChanged,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  hintText: 'Digite para buscar o jogo',
                  suffixIcon: _searching
                      ? const Padding(
                          padding: EdgeInsets.all(14),
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : Icon(Icons.search, color: p.textMuted),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Informe o título' : null,
              ),
            ),
            if (!RawgApi.isConfigured)
              _Hint(
                'Sugestões desativadas: rode o app com '
                '--dart-define-from-file=config/secrets.json',
                color: p.textMuted,
              ),
            if (_searchError != null)
              _Hint(_searchError!, color: AppPalette.of(context).accent),
            if (_suggestions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (final s in _suggestions)
                        ListTile(
                          leading: GameCover(
                            url: s.imageUrl,
                            width: 64,
                            height: 40,
                          ),
                          title: Text(
                            s.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: s.year == null ? null : Text(s.year!),
                          onTap: () => _choose(s),
                        ),
                    ],
                  ),
                ),
              ),
            LabeledField(
              label: 'Plataforma',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    controller: _platform,
                    decoration: const InputDecoration(
                      hintText: 'Ex.: PC, PS5, Switch',
                    ),
                  ),
                  if (_platformOptions.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final name in _platformOptions)
                          _PillChoice(
                            label: name,
                            selected: _platform.text == name,
                            color: AppPalette.of(context).accent,
                            onTap: () => setState(() => _platform.text = name),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            LabeledField(
              label: 'Status',
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in GameStatus.values)
                    _PillChoice(
                      label: s.label,
                      selected: _status == s,
                      color: statusColor(s),
                      onTap: () => setState(() => _status = s),
                    ),
                ],
              ),
            ),
            LabeledField(
              label: 'Nota',
              child: Row(
                children: [
                  for (var i = 1; i <= 5; i++)
                    GestureDetector(
                      onTap: () =>
                          setState(() => _rating = _rating == i ? null : i),
                      child: Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Icon(
                          (_rating ?? 0) >= i
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          size: 38,
                          color: (_rating ?? 0) >= i
                              ? AppPalette.of(context).accent
                              : p.border,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            LabeledTextField(
              label: 'Anotações',
              controller: _notes,
              hint: 'O que você quer lembrar sobre esse jogo?',
              maxLines: 4,
            ),
            const SizedBox(height: 8),
            FilledButton(onPressed: _save, child: const Text('Salvar')),
          ],
        ),
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint(this.text, {required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4, top: 0, bottom: 14),
    child: Text(text, style: TextStyle(fontSize: 12, color: color)),
  );
}

/// Pílula selecionável (plataformas e status).
class _PillChoice extends StatelessWidget {
  const _PillChoice({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: ShapeDecoration(
          color: selected ? color : p.surface,
          shape: const StadiumBorder(),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : p.text,
          ),
        ),
      ),
    );
  }
}

/// Crédito exigido pelos termos da API da RAWG (discreto, ao lado do título).
class _RawgCredit extends StatelessWidget {
  const _RawgCredit();

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => launchUrl(
      Uri.parse('https://rawg.io'),
      mode: LaunchMode.externalApplication,
    ),
    child: Text(
      'via RAWG',
      style: TextStyle(
        fontSize: 12,
        color: AppPalette.of(context).textMuted,
        decoration: TextDecoration.underline,
        decorationColor: AppPalette.of(context).textMuted,
      ),
    ),
  );
}
