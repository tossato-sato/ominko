import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/game.dart';
import '../state/game_store.dart';

/// Tela de cadastro/edição de jogo.
class GameFormScreen extends StatefulWidget {
  const GameFormScreen({super.key, this.game});
  final Game? game;

  @override
  State<GameFormScreen> createState() => _GameFormScreenState();
}

class _GameFormScreenState extends State<GameFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.game?.title);
  late final _platform = TextEditingController(text: widget.game?.platform);
  late final _notes = TextEditingController(text: widget.game?.notes);
  late GameStatus _status = widget.game?.status ?? GameStatus.backlog;
  late int? _rating = widget.game?.rating;

  @override
  void dispose() {
    _title.dispose();
    _platform.dispose();
    _notes.dispose();
    super.dispose();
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
      createdAt: widget.game?.createdAt,
    );
    await context.read<GameStore>().upsert(game);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.game == null ? 'Novo jogo' : 'Editar jogo'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Título *'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Informe o título' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _platform,
              decoration: const InputDecoration(labelText: 'Plataforma'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<GameStatus>(
              initialValue: _status,
              decoration: const InputDecoration(labelText: 'Status'),
              items: [
                for (final s in GameStatus.values)
                  DropdownMenuItem(value: s, child: Text(s.label)),
              ],
              onChanged: (v) => setState(() => _status = v!),
            ),
            const SizedBox(height: 12),
            const Text('Nota'),
            Row(
              children: [
                for (var i = 1; i <= 5; i++)
                  IconButton(
                    icon: Icon(
                        (_rating ?? 0) >= i ? Icons.star : Icons.star_border),
                    onPressed: () =>
                        setState(() => _rating = _rating == i ? null : i),
                  ),
              ],
            ),
            TextFormField(
              controller: _notes,
              decoration: const InputDecoration(labelText: 'Anotações'),
              maxLines: 4,
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _save, child: const Text('Salvar')),
          ],
        ),
      ),
    );
  }
}
