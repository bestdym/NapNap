import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:napnap/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {
    // Tetap lanjut berjalan meski .env tidak ditemukan atau kosong.
  }

  // Inisialisasi service (notifikasi & background service) dapat dipanggil
  // di sini atau secara lazy saat fitur pertama kali diaktifkan.

  runApp(
    const ProviderScope(
      child: NapNapApp(),
    ),
  );
}
