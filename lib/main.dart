import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:napnap/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inisialisasi service (notifikasi & background service) dapat dipanggil
  // di sini atau secara lazy saat fitur pertama kali diaktifkan.

  runApp(
    const ProviderScope(
      child: NapNapApp(),
    ),
  );
}
