/* import 'package:flutter/material.dart';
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
        padding: const EdgeInsets.fromLTRB(16, 50, 16, 16),
        child: Align(
          alignment: Alignment.topCenter,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'โปรแกรมคัดกรองผู้เข้ารับบริการสุขภาพทางเลือก การอบสมุนไพร',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 30),

              // ---------- ข้อ 1 - 4 ชิดซ้าย ----------
              Padding(
                padding: const EdgeInsets.only(left: 10),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        '1. กรอกข้อมูลด้านสุขภาพ',
                        style: TextStyle(fontSize: 18),
                      ),
                      SizedBox(height: 5),
                      Text(
                        '2. กรอกข้อมูลด้านความพร้อมของร่างกาย',
                        style: TextStyle(fontSize: 18),
                      ),
                      SizedBox(height: 5),
                      Text(
                        '3. เลือกโปรแกรมรับบริการ',
                        style: TextStyle(fontSize: 18),
                      ),
                      SizedBox(height: 5),
                      Text(
                        '4. เลือกระยะเวลาการอบไอน้ำสมุนไพร',
                        style: TextStyle(fontSize: 18),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 50),

              SizedBox(
                width: double.infinity,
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
 */

import 'package:flutter/material.dart';
import 'inputdata.dart';

class PageOne extends StatelessWidget {
  const PageOne({super.key});

  @override
  Widget build(BuildContext context) {
    const primaryGreen = Color.fromARGB(255, 2, 90, 6);
    const buttonGreen = Color.fromARGB(255, 2, 118, 6);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Herbal Steam Care',
          style: TextStyle(fontSize: 24, color: Colors.white),
        ),
        backgroundColor: primaryGreen,
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
        child: Column(
          children: [
            // หัวข้อบน (แนววิชาการ/สาธารณสุข)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.black12),
                boxShadow: const [
                  BoxShadow(
                    blurRadius: 10,
                    offset: Offset(0, 6),
                    color: Colors.black12,
                  ),
                ],
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'โปรแกรมคัดกรองผู้เข้ารับบริการ',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'บริการสุขภาพทางเลือก: การอบสมุนไพร',
                    style: TextStyle(fontSize: 16, color: Colors.black87),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'กรุณาทำตามขั้นตอนต่อไปนี้ก่อนรับบริการ',
                    style: TextStyle(fontSize: 14, color: Colors.black54),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Step UI (คำอธิบายอย่างเดียว)
            Expanded(
              child: ListView(
                children: const [
                  StepCard(
                    index: 1,
                    title: 'กรอกข้อมูลด้านสุขภาพ',
                    subtitle: 'เช่น โรคประจำตัว อาการสำคัญ ยาที่ใช้อยู่',
                    icon: Icons.health_and_safety_outlined,
                  ),
                  StepCard(
                    index: 2,
                    title: 'กรอกข้อมูลด้านความพร้อมของร่างกาย',
                    subtitle: 'เช่น วัดไข้/ความดัน ความเสี่ยงอ่อนเพลีย',
                    icon: Icons.monitor_heart_outlined,
                  ),
                  StepCard(
                    index: 3,
                    title: 'เลือกโปรแกรมรับบริการ',
                    subtitle: 'เลือกสูตร/รูปแบบการอบสมุนไพรตามความเหมาะสม',
                    icon: Icons.fact_check_outlined,
                  ),
                  StepCard(
                    index: 4,
                    title: 'เลือกระยะเวลาการอบไอน้ำสมุนไพร',
                    subtitle: 'เช่น 10 / 15 / 20 นาที (ขึ้นกับการประเมิน)',
                    icon: Icons.timer_outlined,
                    isLast: true,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),

            // ปุ่มไปหน้าถัดไป
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: buttonGreen,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const Inputdata()),
                  );
                },
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text(
                  'เริ่มกรอกข้อมูล',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// การ์ดขั้นตอนแบบคงที่ (ไม่มี isActive / isDone / check)
class StepCard extends StatelessWidget {
  final int index;
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isLast;

  const StepCard({
    super.key,
    required this.index,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = Colors.green.shade700;
    final bgColor = Colors.green.shade50;

    return Stack(
      children: [
        // เส้นเชื่อมระหว่าง step
        Positioned(
          left: 23,
          top: 52,
          bottom: isLast ? 24 : 0,
          child: Container(width: 2, color: Colors.black12),
        ),

        Container(
          margin: const EdgeInsets.only(bottom: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // วงกลมเลขแบบคงที่
              SizedBox(
                width: 46,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: Colors.green.shade700,
                      shape: BoxShape.circle,
                      boxShadow: const [
                        BoxShadow(
                          blurRadius: 8,
                          offset: Offset(0, 4),
                          color: Colors.black12,
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$index',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 10),

              // กล่องเนื้อหา
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borderColor),
                    boxShadow: const [
                      BoxShadow(
                        blurRadius: 10,
                        offset: Offset(0, 6),
                        color: Colors.black12,
                      ),
                    ],
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(icon, size: 26, color: Colors.green.shade800),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: const TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              subtitle,
                              style: const TextStyle(
                                fontSize: 13.5,
                                color: Colors.black54,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
