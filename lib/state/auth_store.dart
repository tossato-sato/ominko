import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/supabase_config.dart';
import '../utils/username.dart';

/// Estado da conta: quem está logado, entrar, criar conta e sair.
class AuthStore extends ChangeNotifier {
  AuthStore() {
    if (!SupabaseConfig.isConfigured) return;
    _sub = _auth.onAuthStateChange.listen((_) => notifyListeners());
  }

  StreamSubscription<AuthState>? _sub;
  GoTrueClient get _auth => Supabase.instance.client.auth;

  /// Sem Supabase configurado, o app roda só no aparelho (sem login).
  bool get cloudEnabled => SupabaseConfig.isConfigured;

  User? get user => cloudEnabled ? _auth.currentUser : null;
  bool get isSignedIn => user != null;

  Future<void> signIn({required String email, required String password}) =>
      _guard(() => _auth.signInWithPassword(
            email: email.trim(),
            password: password,
          ));

  Future<void> signUp({
    required String name,
    required String username,
    required String email,
    required String password,
  }) =>
      _guard(() async {
        final handle = cleanUsername(username);
        final free = await Supabase.instance.client
            .rpc('username_available', params: {'candidate': handle});
        if (free != true) throw const AuthFailure('Esse @apelido já está em uso.');

        final res = await _auth.signUp(
          email: email.trim(),
          password: password,
          // O banco usa isso para criar o perfil (ver schema.sql).
          data: {'name': name.trim(), 'username': handle},
        );
        if (res.session == null) {
          throw const AuthFailure(
            'Conta criada! Confirme pelo link enviado ao seu e-mail e depois entre.',
          );
        }
      });

  Future<void> signOut() => _auth.signOut();

  /// Converte erros do Supabase em mensagens em português.
  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on AuthFailure {
      rethrow;
    } on AuthException catch (e) {
      throw AuthFailure(_translate(e));
    } catch (_) {
      throw const AuthFailure(
          'Não foi possível conectar. Verifique sua internet.');
    }
  }

  String _translate(AuthException e) {
    final msg = e.message.toLowerCase();
    if (msg.contains('invalid login')) return 'E-mail ou senha incorretos.';
    if (msg.contains('already registered')) {
      return 'Já existe uma conta com esse e-mail.';
    }
    if (msg.contains('password')) {
      return 'A senha precisa ter pelo menos 6 caracteres.';
    }
    if (msg.contains('email') && msg.contains('invalid')) {
      return 'E-mail inválido.';
    }
    if (msg.contains('not confirmed')) {
      return 'Confirme seu e-mail pelo link que enviamos antes de entrar.';
    }
    if (msg.contains('database error')) {
      return 'Esse @apelido já está em uso ou é inválido.';
    }
    return e.message;
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

/// Erro de login/cadastro com mensagem pronta para mostrar ao usuário.
class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;
  @override
  String toString() => message;
}
