import 'package:flutter/material.dart';
import 'package:herbalsteam_care/inputdata.dart';
import 'package:herbalsteam_care/pageone.dart';

void main() {
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false, // Remove debug banner
      initialRoute: "/pageone",
      routes: {
        "/pageone": (context) => const PageOne(),
        "/inputdata": (context) => const Inputdata(),
      },
    );
  }
}
