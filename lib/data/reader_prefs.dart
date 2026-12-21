import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum ReaderTheme { light, sepia, dark }

/// Pengaturan tampilan baca yang berlaku untuk semua buku EPUB.
class ReaderPrefs extends ChangeNotifier {
  ReaderPrefs._(this._prefs)
      : _theme = ReaderTheme.values.firstWhere(
          (t) => t.name == _prefs.getString(_kTheme),
          orElse: () => ReaderTheme.light,
        ),
        _fontPercent = _prefs.getInt(_kFont) ?? 100,
        _lineHeight = _prefs.getDouble(_kLine) ?? 1.5;

  static const _kTheme = 'reader.theme';
  static const _kFont = 'reader.fontPercent';
  static const _kLine = 'reader.lineHeight';

  static const minFont = 70;
  static const maxFont = 220;
  static const fontStep = 10;

  final SharedPreferences _prefs;
  ReaderTheme _theme;
  int _fontPercent;
  double _lineHeight;

  ReaderTheme get theme => _theme;
  int get fontPercent => _fontPercent;
  double get lineHeight => _lineHeight;

  static Future<ReaderPrefs> open() async =>
      ReaderPrefs._(await SharedPreferences.getInstance());

  Future<void> setTheme(ReaderTheme value) async {
    _theme = value;
    await _prefs.setString(_kTheme, value.name);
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
