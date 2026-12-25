import 'package:shared_preferences/shared_preferences.dart';

import '../app_texts.dart';

/// Guarda o idioma escolhido pelo usuário.
class LanguageStorage {
  static const _key = 'language';

  /// Retorna null se o usuário ainda não escolheu um idioma.
  ///
  /// O navegador pode bloquear o armazenamento; nesse caso o app abre
  /// normalmente, como se não houvesse escolha salva.
  Future<AppLanguage?> load() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      return AppLanguage.values.asNameMap()[preferences.getString(_key)];
    } catch (_) {
      return null;
    }
  }

  Future<void> save(AppLanguage language) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_key, language.name);
    } catch (_) {
      // Sem armazenamento, a escolha vale só até fechar o app.
    }
  }
}
