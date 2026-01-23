import 'package:flutter/material.dart';
import 'inputdata.dart';

class PageOne extends StatefulWidget {
  const PageOne({super.key});

  @override
  State<PageOne> createState() => _PageOneState();
}

class _PageOneState extends State<PageOne> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Herbal Steam Care',
          style: TextStyle(fontSize: 24, color: Colors.white),
        ),
        backgroundColor: const Color.fromARGB(255, 2, 90, 6),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(
          16,
          50,
          16,
          16,
        ), // บน 12 ให้ห่าง AppBar นิดหน่อย
        child: Align(
          alignment: Alignment.topCenter, // ชิดด้านบน
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'โปรแกรมคัดกรองผู้เข้ารับบริการสุขภาพทางเลือก การอบสมุนไพร',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              const Text(
                '1. กรอกข้อมูลด้านสุขภาพ',
                style: TextStyle(fontSize: 18),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 5),
              const Text(
                '2. กรอกข้อมูลด้านความพร้อมของร่างกาย',
                style: TextStyle(fontSize: 18),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 5),
              const Text(
                '3. เลือกโปรแกรมรับบริการ',
                style: TextStyle(fontSize: 18),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 5),
              const Text(
                '4. เลือกระยะเวลาการอบไอน้ำสมุนไพร',
                style: TextStyle(fontSize: 18),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 50),

              SizedBox(
                width: double.infinity, // ปุ่มเต็มความกว้าง
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color.fromARGB(255, 2, 118, 6),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const Inputdata()),
                    );
                  },
                  child: const Text(
                    'เริ่มกรอกข้อมูล',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
