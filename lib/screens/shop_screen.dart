import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/points_repository.dart';
import '../models/shop.dart';
import '../state/points_store.dart';
import '../state/profile_store.dart';
import '../theme/app_theme.dart';
import '../widgets/form_fields.dart';
import '../widgets/profile_avatar.dart';

/// Loja: saldo, itens por tipo (comprar / equipar) e extrato de pontos.
class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<PointsStore>().refresh(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final store = context.watch<PointsStore>();

    return Scaffold(
      appBar: AppBar(title: const Text('Loja')),
      body: RefreshIndicator(
        onRefresh: store.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            const PointsBalanceCard(),
            const SizedBox(height: 12),
            Text(
              'Ganhe pontos zerando jogos (+50), cadastrando jogos (+5), '
              'fazendo amizades (+20) e entrando no app todo dia (+10).',
              style: TextStyle(color: p.textMuted, height: 1.4, fontSize: 13),
            ),
            const SizedBox(height: 20),
            if (store.error != null)
              Text(store.error!, style: TextStyle(color: p.textMuted))
            else if (store.loading && store.items.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
              for (final kind in ItemKind.values)
                if (store.itemsOf(kind).isNotEmpty) ...[
                  FormSectionTitle(kind.label),
                  _KindGrid(kind: kind, items: store.itemsOf(kind)),
                  const SizedBox(height: 24),
                ],
              if (store.history.isNotEmpty) ...[
                const FormSectionTitle('Extrato'),
                _History(entries: store.history),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

/// Saldo de pontos em destaque.
class PointsBalanceCard extends StatelessWidget {
  const PointsBalanceCard({super.key, this.onTap});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final balance = context.watch<PointsStore>().balance;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: p.accent.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.toll, color: p.accent),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Seus pontos',
                      style: TextStyle(fontSize: 13, color: p.textMuted),
                    ),
                    Text(
                      '$balance',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: p.text,
                      ),
                    ),
                  ],
                ),
              ),
              if (onTap != null) ...[
                Text(
                  'Loja',
                  style: TextStyle(
                    color: p.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Icon(Icons.chevron_right, color: p.accent),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Itens de um tipo em grade de 2 colunas.
class _KindGrid extends StatelessWidget {
  const _KindGrid({required this.kind, required this.items});
  final ItemKind kind;
  final List<ShopItem> items;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        const gap = 12.0;
        final w = (c.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final item in items)
              SizedBox(
                width: w,
                child: _ItemCard(item: item),
              ),
          ],
        );
      },
    );
  }
}

class _ItemCard extends StatefulWidget {
  const _ItemCard({required this.item});
  final ShopItem item;

  @override
  State<_ItemCard> createState() => _ItemCardState();
}

class _ItemCardState extends State<_ItemCard> {
  bool _busy = false;

  String? _equippedId(BuildContext context) {
    final profile = context.watch<ProfileStore>().profile;
    return switch (widget.item.kind) {
      ItemKind.border => profile.borderItem,
      ItemKind.accent => profile.accentItem,
      ItemKind.badge => profile.badgeItem,
      ItemKind.frame => profile.frameItem,
      ItemKind.theme => profile.themeItem,
    };
  }

  void _toast(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _buy() async {
    final item = widget.item;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text('Comprar "${item.name}"?'),
        content: Text('Custa ${item.price} pontos.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Comprar'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _run(() async {
      await context.read<PointsStore>().buy(item);
      if (!mounted) return;
      // Já equipa o que acabou de comprar.
      await _equip(item.id, silent: true);
      _toast('"${item.name}" comprado e equipado!');
    });
  }

  Future<void> _equip(String? id, {bool silent = false}) async {
    final points = context.read<PointsStore>();
    final profiles = context.read<ProfileStore>();
    await points.equip(widget.item.kind, id);
    await profiles.load();
    if (!silent && mounted) {
      _toast(id == null ? 'Item removido do perfil.' : 'Equipado!');
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } on PurchaseException catch (e) {
      if (mounted) _toast(e.message);
    } catch (e) {
      debugPrint('Falha na loja: $e');
      if (mounted) _toast('Não deu certo. Verifique a internet.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final item = widget.item;
    final store = context.watch<PointsStore>();
    final owned = store.owns(item.id);
    final equipped = _equippedId(context) == item.id;
    final affordable = store.balance >= item.price;

    final Widget action;
    if (_busy) {
      action = const SizedBox(
        height: 36,
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    } else if (equipped) {
      action = FilledButton.tonal(
        style: _compact,
        onPressed: () => _run(() => _equip(null)),
        child: const Text('Tirar'),
      );
    } else if (owned) {
      action = FilledButton(
        style: _compact,
        onPressed: () => _run(() => _equip(item.id)),
        child: const Text('Equipar'),
      );
    } else {
      action = FilledButton.icon(
        style: _compact,
        onPressed: affordable ? _buy : null,
        icon: const Icon(Icons.toll, size: 16),
        label: Text('${item.price}'),
      );
    }

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        side: equipped
            ? BorderSide(color: p.accent, width: 2)
            : BorderSide.none,
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            SizedBox(
              height: 64,
              child: Center(child: _Preview(item: item)),
            ),
            const SizedBox(height: 8),
            Text(
              item.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontWeight: FontWeight.w700, color: p.text),
            ),
            const SizedBox(height: 8),
            SizedBox(width: double.infinity, child: action),
          ],
        ),
      ),
    );
  }

  static final _compact = FilledButton.styleFrom(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    visualDensity: VisualDensity.compact,
    textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
  );
}

/// Amostra visual do item.
class _Preview extends StatelessWidget {
  const _Preview({required this.item});
  final ShopItem item;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final profile = context.watch<ProfileStore>().profile;
    switch (item.kind) {
      case ItemKind.border:
        return ProfileAvatar(
          initials: profile.initials,
          photoPath: profile.photoPath,
          borderItem: item.id,
          size: 60,
        );
      case ItemKind.accent:
        final color = ShopVisuals.accent(item.id) ?? p.accent;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: color,
              child: const Icon(Icons.add, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 6),
            for (var i = 0; i < 3; i++)
              Icon(Icons.star_rounded, color: color, size: 18),
          ],
        );
      case ItemKind.badge:
        return ProfileBadge(itemId: item.id);
      case ItemKind.frame:
        final frame = ShopVisuals.frame(item.id);
        return Container(
          width: 110,
          height: 40,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            gradient: frame == null
                ? null
                : LinearGradient(colors: frame.colors),
            boxShadow: frame?.glow == true
                ? [
                    for (final c in frame!.colors)
                      BoxShadow(
                        color: c.withValues(alpha: 0.5),
                        blurRadius: 10,
                      ),
                  ]
                : null,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(7),
              color: p.background,
            ),
          ),
        );
      case ItemKind.theme:
        final style = ShopVisuals.theme(item.id);
        if (style == null) return const SizedBox.shrink();
        return _ThemePreview(palette: style.of(Theme.of(context).brightness));
    }
  }
}

/// Miniatura do app nas cores do tema: fundo, cartão, textos e destaque.
class _ThemePreview extends StatelessWidget {
  const _ThemePreview({required this.palette});
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final t = palette;
    Widget line(double w, Color c) => Container(
      width: w,
      height: 5,
      decoration: BoxDecoration(
        color: c,
        borderRadius: BorderRadius.circular(3),
      ),
    );
    return Container(
      width: 110,
      height: 60,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: t.background,
        gradient: t.backgroundGradient == null
            ? null
            : LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: t.backgroundGradient!,
              ),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: t.border),
      ),
      child: Stack(
        children: [
          Container(
            width: 62,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: t.surface,
              borderRadius: BorderRadius.circular(t.cardRadius / 3),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                line(44, t.text),
                line(56, t.textMuted),
                line(30, t.accent),
              ],
            ),
          ),
          // Mini capa com a moldura do tema.
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              width: 30,
              height: 44,
              padding: EdgeInsets.all(
                t.cover.borderColors.isEmpty ? 0 : t.cover.borderWidth / 2,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(t.cover.radius / 3),
                gradient: t.cover.borderColors.length > 1
                    ? LinearGradient(colors: t.cover.borderColors)
                    : null,
              ),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(t.cover.radius / 4),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [t.accent.withValues(alpha: 0.55), t.accent],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _History extends StatelessWidget {
  const _History({required this.entries});
  final List<PointsEntry> entries;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    String date(DateTime d) =>
        '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';
    return Card(
      child: Column(
        children: [
          for (var i = 0; i < entries.length; i++) ...[
            if (i > 0) Divider(height: 1, indent: 16, color: p.border),
            ListTile(
              dense: true,
              title: Text(
                entries[i].label,
                style: TextStyle(color: p.text, fontSize: 15),
              ),
              subtitle: Text(
                date(entries[i].createdAt),
                style: TextStyle(color: p.textMuted),
              ),
              trailing: Text(
                '${entries[i].amount > 0 ? '+' : ''}${entries[i].amount}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: entries[i].amount > 0
                      ? const Color(0xFF2ECC40)
                      : p.textMuted,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
