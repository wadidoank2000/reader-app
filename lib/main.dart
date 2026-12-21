import 'package:flutter/material.dart';

import 'core/entitlement.dart';
import 'core/licenses.dart';
import 'core/theme.dart';
import 'data/library_store.dart';
import 'data/reader_prefs.dart';
import 'ui/library_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerBundledLicenses();
  final store = await LibraryStore.open();
  final prefs = await ReaderPrefs.open();
  final entitlement = EntitlementService();
  runApp(ReaderApp(store: store, prefs: prefs, entitlement: entitlement));
}

class ReaderApp extends StatelessWidget {
  const ReaderApp({
    super.key,
    required this.store,
    required this.prefs,
    required this.entitlement,
  });

  final LibraryStore store;
  final ReaderPrefs prefs;
  final EntitlementService entitlement;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LavReader',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      home: LibraryScreen(store: store, prefs: prefs, entitlement: entitlement),
    );
  }
}
