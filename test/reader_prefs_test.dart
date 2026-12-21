import 'package:flutter_test/flutter_test.dart';
import 'package:reader_app/data/reader_prefs.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('nilai bawaan saat belum ada pengaturan tersimpan', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await ReaderPrefs.open();

    expect(prefs.theme, ReaderTheme.light);
    expect(prefs.font, ReaderFont.book);
    expect(prefs.align, ReaderAlign.book);
    expect(prefs.margin, ReaderMargin.medium);
    expect(prefs.fontPercent, 100);
  });

  test('pengaturan tersimpan dan dibaca kembali', () async {
    SharedPreferences.setMockInitialValues({});
    final first = await ReaderPrefs.open();
    await first.setFont(ReaderFont.serif);
    await first.setAlign(ReaderAlign.justify);
    await first.setMargin(ReaderMargin.large);

    final second = await ReaderPrefs.open();
    expect(second.font, ReaderFont.serif);
    expect(second.align, ReaderAlign.justify);
    expect(second.margin, ReaderMargin.large);
  });

  test('nilai tersimpan yang tidak dikenal kembali ke bawaan', () async {
    SharedPreferences.setMockInitialValues({
      'reader.fontFamily': 'tidak-ada',
      'reader.margin': 'raksasa',
    });
    final prefs = await ReaderPrefs.open();

    expect(prefs.font, ReaderFont.book);
    expect(prefs.margin, ReaderMargin.medium);
  });

  test('font bawaan buku tidak menimpa CSS buku', () {
    expect(ReaderFont.book.css, isEmpty);
    expect(ReaderFont.serif.css, isNotEmpty);
  });
}
