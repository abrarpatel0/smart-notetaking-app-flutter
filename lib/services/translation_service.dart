import 'package:translator/translator.dart';

class TranslationService {
  TranslationService._();

  static final GoogleTranslator _translator = GoogleTranslator();

  static Future<String> translateText(
    String text,
    String targetLanguageCode,
  ) async {
    try {
      if (text.trim().isEmpty) {
        return '';
      }
      final translation = await _translator.translate(
        text,
        to: targetLanguageCode,
      );
      return translation.text;
    } catch (_) {
      return text;
    }
  }
}
