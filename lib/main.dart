// BoilieLab Mobile - Main Entry Point
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:boilielab_mobile/src/app/app.dart';
import 'package:boilielab_mobile/src/core/database/app_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initSharedPreferences();

  runApp(
    UncontrolledProviderScope(
      container: ProviderContainer(),
      child: const BoilieLabApp(),
    ),
  );
}