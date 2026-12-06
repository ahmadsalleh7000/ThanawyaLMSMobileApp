import 'package:flutter/widgets.dart';

extension BilingualContext on BuildContext {
  bool get isArabic => Localizations.localeOf(this).languageCode == 'ar';

  /// Server content ships Arabic as the primary field and English as `…En`.
  String pick(String? arabic, String? english) =>
      isArabic ? (arabic ?? english ?? '') : (english ?? arabic ?? '');
}

final _arabic = RegExp(r'[؀-ۿ]');

/// Content language can differ from the UI language (like HTML dir="auto").
TextDirection contentDirection(String text) =>
    _arabic.hasMatch(text) ? TextDirection.rtl : TextDirection.ltr;
