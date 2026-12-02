/// Regras do @apelido (iguais às do banco, em supabase/schema.sql):
/// 3 a 20 caracteres, só letras sem acento, números, "_" e ".".
final _pattern = RegExp(r'^[a-zA-Z0-9_.]{3,20}$');

/// Limpa o que o usuário digitou: tira o "@" do começo e espaços.
String cleanUsername(String input) =>
    input.trim().replaceFirst(RegExp('^@'), '');

/// Devolve a mensagem de erro, ou null se o @apelido for válido.
String? validateUsername(String? input) {
  final value = cleanUsername(input ?? '');
  if (value.isEmpty) return 'Escolha um @apelido';
  if (value.length < 3) return 'Mínimo de 3 caracteres';
  if (value.length > 20) return 'Máximo de 20 caracteres';
  if (!_pattern.hasMatch(value)) {
    return 'Use só letras sem acento, números, _ e .';
  }
  return null;
}
