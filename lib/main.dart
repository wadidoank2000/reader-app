import 'package:flutter/material.dart';

import 'core/entitlement.dart';
import 'core/theme.dart';
import 'data/library_store.dart';
import 'ui/library_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await LibraryStore.open();
  final entitlement = EntitlementService();
  runApp(ReaderApp(store: store, entitlement: entitlement));
}

class ReaderApp extends StatelessWidget {
  const ReaderApp({super.key, required this.store, required this.entitlement});

  final LibraryStore store;
  final EntitlementService entitlement;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Reader',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      home: LibraryScreen(store: store, entitlement: entitlement),
    );
  }
}
