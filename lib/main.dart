import 'package:flutter/material.dart';

import 'src/rust/frb_generated.dart';
import 'ui/home_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await RustLib.init();
  runApp(const DuckDbApp());
}

class DuckDbApp extends StatelessWidget {
  const DuckDbApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'DuckDB Flutter',
        theme: ThemeData(colorSchemeSeed: Colors.indigo),
        home: const HomePage(),
      );
}
