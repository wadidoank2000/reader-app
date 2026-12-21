import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum ReaderTheme { light, sepia, dark }

/// Jenis huruf. [book] memakai font bawaan buku. Lainnya memakai font sistem.
enum ReaderFont {
  book('Bawaan buku', ''),
  serif('Serif', "Georgia, 'Noto Serif', 'Times New Roman', serif"),
  sans('Sans-serif', "Roboto, 'Noto Sans', 'Helvetica Neue', Arial, sans-serif"),
  mono('Monospace', "'Roboto Mono', 'Courier New', monospace");

  const ReaderFont(this.label, this.css);
  final String label;
  final String css;
}

enum ReaderAlign {
  book('Bawaan'),
  left('Kiri'),
  justify('Rata');

  const ReaderAlign(this.label);
  final String label;
}

/// Margin kiri dan kanan halaman, dalam piksel CSS.
enum ReaderMargin {
  small('Sempit', 8),
  medium('Sedang', 24),
  large('Lebar', 48);

  const ReaderMargin(this.label, this.px);
  final String label;
  final int px;
}

/// Pengaturan tampilan baca yang berlaku untuk semua buku EPUB.
class ReaderPrefs extends ChangeNotifier {
  ReaderPrefs._(this._prefs)
      : _theme = _enumOf(ReaderTheme.values, _prefs.getString(_kTheme), ReaderTheme.light),
        _font = _enumOf(ReaderFont.values, _prefs.getString(_kFontFamily), ReaderFont.book),
        _align = _enumOf(ReaderAlign.values, _prefs.getString(_kAlign), ReaderAlign.book),
        _margin = _enumOf(ReaderMargin.values, _prefs.getString(_kMargin), ReaderMargin.medium),
        _fontPercent = _prefs.getInt(_kFont) ?? 100,
        _lineHeight = _prefs.getDouble(_kLine) ?? 1.5;

  static const _kTheme = 'reader.theme';
  static const _kFont = 'reader.fontPercent';
  static const _kLine = 'reader.lineHeight';
  static const _kFontFamily = 'reader.fontFamily';
  static const _kAlign = 'reader.align';
  static const _kMargin = 'reader.margin';

  static const minFont = 70;
  static const maxFont = 220;
  static const fontStep = 10;

  final SharedPreferences _prefs;
  ReaderTheme _theme;
  ReaderFont _font;
  ReaderAlign _align;
  ReaderMargin _margin;
  int _fontPercent;
  double _lineHeight;

  ReaderTheme get theme => _theme;
  ReaderFont get font => _font;
  ReaderAlign get align => _align;
  ReaderMargin get margin => _margin;
  int get fontPercent => _fontPercent;
  double get lineHeight => _lineHeight;

  static T _enumOf<T extends Enum>(List<T> values, String? name, T fallback) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return fallback;
  }

  static Future<ReaderPrefs> open() async =>
      ReaderPrefs._(await SharedPreferences.getInstance());

  Future<void> setTheme(ReaderTheme value) async {
    _theme = value;
    await _prefs.setString(_kTheme, value.name);
    notifyListeners();
  }

  Future<void> setFont(ReaderFont value) async {
    _font = value;
    await _prefs.setString(_kFontFamily, value.name);
    notifyListeners();
  }

  Future<void> setAlign(ReaderAlign value) async {
    _align = value;
    await _prefs.setString(_kAlign, value.name);
    notifyListeners();
  }

  Future<void> setMargin(ReaderMargin value) async {
    _margin = value;
    await _prefs.setString(_kMargin, value.name);
    notifyListeners();
  }

  Future<void> setFontPercent(int value) async {
    _fontPercent = value.clamp(minFont, maxFont);
    await _prefs.setInt(_kFont, _fontPercent);
    notifyListeners();
  }

  Future<void> setLineHeight(double value) async {
    _lineHeight = value.clamp(1.2, 2.2);
    await _prefs.setDouble(_kLine, _lineHeight);
    notifyListeners();
  }
}
