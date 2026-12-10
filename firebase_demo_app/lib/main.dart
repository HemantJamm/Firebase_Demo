import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: InsightUserRoot()));
}

class InsightUserRoot extends StatelessWidget {
  const InsightUserRoot({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Insight Demo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0F6E56),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      home: const AppBootstrap(),
    );
  }
}
