import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/flutter_web_plugins.dart'; // Add for URL strategy
import 'package:herbalsteam_care/inputdata.dart';
import 'package:herbalsteam_care/pageone.dart';
import 'package:herbalsteam_care/status_page.dart';
import 'package:herbalsteam_care/mqtt_service.dart';

void main() {
  usePathUrlStrategy(); // Configure for path-based routing (no #)
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    // สร้าง instance เดียวกัน (ถ้าเป็นไปได้ควรใช้ Provider ในงานจริง แต่เบื้องต้นส่งไปก่อน)
    final mqttService = MqttService();
    return MaterialApp(
      debugShowCheckedModeBanner: false, // Remove debug banner
      initialRoute: "/pageone",
      routes: {
        "/pageone": (context) => const PageOne(),
        "/inputdata": (context) => const Inputdata(),
        "/status": (context) => StatusPage(
              mqttService: mqttService,
              sentPayload: 'เปิดจากแท็บใหม่', 
            ),
      },
    );
  }
}
