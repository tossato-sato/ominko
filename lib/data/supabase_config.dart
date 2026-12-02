/// Chaves do Supabase, vindas de `--dart-define-from-file=config/secrets.json`.
///
/// Sem elas o app funciona em "modo local" (como antes: tudo só no aparelho).
class SupabaseConfig {
  static const url = String.fromEnvironment('SUPABASE_URL');
  static const publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  static bool get isConfigured => url.isNotEmpty && publishableKey.isNotEmpty;
}
