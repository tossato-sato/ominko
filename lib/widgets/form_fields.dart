import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Título de seção de formulário (ex.: "Informações").
class FormSectionTitle extends StatelessWidget {
  const FormSectionTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 12),
        child: Text(
          text.toUpperCase(),
          style: TextStyle(
            fontSize: 12,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w700,
            color: AppPalette.of(context).textMuted,
          ),
        ),
      );
}

/// Campo com o título fixo acima (em vez da etiqueta flutuante).
class LabeledField extends StatelessWidget {
  const LabeledField({
    super.key,
    required this.label,
    required this.child,
    this.trailing,
  });

  final String label;
  final Widget child;

  /// Algo opcional à direita do título (ex.: contador, link).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppPalette.of(context).text,
                      ),
                    ),
                  ),
                  ?trailing,
                ],
              ),
            ),
            child,
          ],
        ),
      );
}

/// TextFormField já com o título acima.
class LabeledTextField extends StatelessWidget {
  const LabeledTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.prefix,
    this.maxLines = 1,
    this.validator,
    this.onChanged,
    this.suffixIcon,
    this.capitalization = TextCapitalization.sentences,
    this.obscure = false,
    this.keyboardType,
    this.autofillHints,
    this.textInputAction,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? prefix;
  final int maxLines;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final Widget? suffixIcon;
  final TextCapitalization capitalization;
  final bool obscure;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;
  final TextInputAction? textInputAction;

  @override
  Widget build(BuildContext context) => LabeledField(
        label: label,
        child: TextFormField(
          controller: controller,
          maxLines: obscure ? 1 : maxLines,
          obscureText: obscure,
          autocorrect: !obscure,
          enableSuggestions: !obscure,
          keyboardType: keyboardType,
          autofillHints: autofillHints,
          textInputAction: textInputAction,
          validator: validator,
          onChanged: onChanged,
          textCapitalization: capitalization,
          decoration: InputDecoration(
            hintText: hint,
            prefixText: prefix,
            suffixIcon: suffixIcon,
          ),
        ),
      );
}
