import 'package:flutter/services.dart';

class DateTextFormatter extends TextInputFormatter {
  /// true: DD/MM/AAAA. false: YYYY/MM/DD.
  final bool dayFirst;

  DateTextFormatter({required this.dayFirst});

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final newText = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');

    if (newText == oldValue.text.replaceAll(RegExp(r'[^0-9]'), '')) {
      return newValue;
    }

    final truncatedText = (newText.length > 8)
        ? newText.substring(0, 8)
        : newText;

    // Posições das barras: depois de DD e MM, ou depois de YYYY e MM.
    final firstSlash = dayFirst ? 2 : 4;
    final secondSlash = dayFirst ? 4 : 6;

    var formattedText = '';
    if (truncatedText.length > secondSlash) {
      formattedText =
          '${truncatedText.substring(0, firstSlash)}/${truncatedText.substring(firstSlash, secondSlash)}/${truncatedText.substring(secondSlash)}';
    } else if (truncatedText.length > firstSlash) {
      formattedText =
          '${truncatedText.substring(0, firstSlash)}/${truncatedText.substring(firstSlash)}';
    } else {
      formattedText = truncatedText;
    }

    int selectionIndex =
        newValue.selection.end + (formattedText.length - newValue.text.length);

    if (selectionIndex < 0) selectionIndex = 0;
    if (selectionIndex > formattedText.length) {
      selectionIndex = formattedText.length;
    }

    return TextEditingValue(
      text: formattedText,
      selection: TextSelection.collapsed(offset: selectionIndex),
    );
  }
}
