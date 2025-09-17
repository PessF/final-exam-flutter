import 'package:flutter/material.dart';
import 'package:flutter_application_1/pages/home.dart';

// 👇 เพิ่มเข้ามา
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  // ✅ สำหรับ desktop (Windows/Linux/MacOS)
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Book Borrow App',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}
