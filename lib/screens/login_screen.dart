import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/auth_store.dart';
import '../theme/app_theme.dart';
import '../utils/username.dart';
import '../widgets/form_fields.dart';

/// Entrar ou criar conta.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  bool _creating = false; // false = Entrar, true = Criar conta
  bool _busy = false;
  bool _showPassword = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _username, _email, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final auth = context.read<AuthStore>();
    try {
      if (_creating) {
        await auth.signUp(
          name: _name.text,
          username: _username.text,
          email: _email.text,
          password: _password.text,
        );
      } else {
        await auth.signIn(email: _email.text, password: _password.text);
      }
      // Sucesso: o AuthGate troca de tela sozinho.
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Image.asset(
                        'assets/branding/ominko_bird.png',
                        height: 88,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Ominko',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: p.text,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _creating
                            ? 'Crie sua conta para salvar tudo na nuvem'
                            : 'Entre para ver seu backlog',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: p.textMuted),
                      ),
                      const SizedBox(height: 28),
                      _ModeToggle(
                        creating: _creating,
                        onChanged: _busy
                            ? null
                            : (v) => setState(() {
                                _creating = v;
                                _error = null;
                              }),
                      ),
                      const SizedBox(height: 24),
                      if (_creating) ...[
                        LabeledTextField(
                          label: 'Nome',
                          controller: _name,
                          hint: 'Como você quer ser chamado',
                          capitalization: TextCapitalization.words,
                          autofillHints: const [AutofillHints.name],
                          textInputAction: TextInputAction.next,
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Informe seu nome'
                              : null,
                        ),
                        LabeledTextField(
                          label: 'Apelido',
                          controller: _username,
                          prefix: '@',
                          hint: 'seu_apelido',
                          capitalization: TextCapitalization.none,
                          autofillHints: const [AutofillHints.newUsername],
                          textInputAction: TextInputAction.next,
                          validator: validateUsername,
                        ),
                      ],
                      LabeledTextField(
                        label: 'E-mail',
                        controller: _email,
                        hint: 'voce@exemplo.com',
                        capitalization: TextCapitalization.none,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        textInputAction: TextInputAction.next,
                        validator: (v) =>
                            (v == null || !v.contains('@') || !v.contains('.'))
                            ? 'Informe um e-mail válido'
                            : null,
                      ),
                      LabeledTextField(
                        label: 'Senha',
                        controller: _password,
                        hint: _creating ? 'Mínimo de 6 caracteres' : null,
                        obscure: !_showPassword,
                        capitalization: TextCapitalization.none,
                        autofillHints: [
                          _creating
                              ? AutofillHints.newPassword
                              : AutofillHints.password,
                        ],
                        textInputAction: TextInputAction.done,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _showPassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: p.textMuted,
                          ),
                          onPressed: () =>
                              setState(() => _showPassword = !_showPassword),
                        ),
                        validator: (v) => (v == null || v.length < 6)
                            ? 'A senha precisa ter pelo menos 6 caracteres'
                            : null,
                      ),
                      if (_error != null) ...[
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppPalette.of(context).accent
                                .withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(
                              AppTheme.radius,
                            ),
                          ),
                          child: Text(
                            _error!,
                            style: TextStyle(
                              color: AppPalette.of(context).accent,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      const SizedBox(height: 4),
                      FilledButton(
                        onPressed: _busy ? null : _submit,
                        child: _busy
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(_creating ? 'Criar conta' : 'Entrar'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Alternador em pílula: Entrar / Criar conta.
class _ModeToggle extends StatelessWidget {
  const _ModeToggle({required this.creating, required this.onChanged});
  final bool creating;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);

    Widget option(String label, bool value) {
      final selected = creating == value;
      return Expanded(
        child: GestureDetector(
          onTap: onChanged == null ? null : () => onChanged!(value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: ShapeDecoration(
              color: selected
                  ? AppPalette.of(context).accent
                  : Colors.transparent,
              shape: const StadiumBorder(),
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : p.text,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: ShapeDecoration(
        color: p.surface,
        shape: const StadiumBorder(),
      ),
      child: Row(
        children: [option('Entrar', false), option('Criar conta', true)],
      ),
    );
  }
}
