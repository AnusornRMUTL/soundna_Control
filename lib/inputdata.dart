import 'package:flutter/material.dart';

class Inputdata extends StatefulWidget {
  const Inputdata({super.key});

  @override
  State<Inputdata> createState() => _InputdataState();
}

class _InputdataState extends State<Inputdata> {
  // ====== Controllers (ส่วนที่ 1) ======
  final _nameCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  final _bpCtrl = TextEditingController();
  final _tempCtrl = TextEditingController();

  // เพศ (Dropdown)
  final List<String> _genderItems = const ['ชาย', 'หญิง', 'อื่นๆ'];
  String? _selectedGender;

  // BMI
  double? _bmiValue;

  // ====== ส่วนที่ 2: 21 ข้อ ======
  final List<String> _screeningItems = const [
    '1. โรคติดต่อร้ายแรงทุกชนิด เช่นวัณโรค  โควิด 19',
    '2. โรคลมชัก',
    '3. หายจากไข้ใหม่',
    '4. โรคหอบหืด หรือขณะมีอาการ',
    '5. ระดูทับไข้ หรือไข้ทับระดู',
    '6. มีการอักเสบจากแผลต่างๆ',
    '7. อ่อนเพลีย อดนอน อดอาหาร',
    '8. ปวดศีรษะชนิดเวียนนศีรษะ',
    '9. โรคความดันโลหติสูง',
    '10. หลังรับประทานอาหารอิ่มใหม่ๆ',
    '11. เด็ก สตรีมีครรภ์',
    '12. ผู้ที่มีแผลผ่าตัดหรือแผลคลอดที่ยังไม่หายสนิท',
    '13. ผู้ป่วยโรคไต',
    '14. ผู้ป่วยโรคหัวใจ',
    '15. ผู้ป่วยโรคเบาหวาน',
    '16. ผู้ป่วยที่มีความดันโลหติสูง',
    '17. ผู้ป่วยอัมพฤกษ์ อัมพาต',
    '18. สตรีหลังคลอดไม่เกิน 1 สัปดาห์',
    '19. โรคทางผิวหนัง เช่นสะเก็ตเงิน เชื้อราผิวหนัง',
    '20. ไม่ได้รับประทานอาหารมาก่อน',
    '21. มาใช้บริการอบไอน้ำสมุนไพร ครั้งแรก',
  ];

  // เก็บคำตอบ yes/no ของแต่ละข้อ (key = 1..21)
  final Map<int, String?> _answers = {};

  @override
  void initState() {
    super.initState();
    _weightCtrl.addListener(_recalcBMI);
    _heightCtrl.addListener(_recalcBMI);
  }

  // ====== BMI ======
  void _recalcBMI() {
    final weight = double.tryParse(_weightCtrl.text.trim());
    final heightCm = double.tryParse(_heightCtrl.text.trim());

    if (weight == null || heightCm == null || weight <= 0 || heightCm <= 0) {
      if (_bmiValue != null) setState(() => _bmiValue = null);
      return;
    }

    final heightM = heightCm / 100.0;
    final bmi = weight / (heightM * heightM);

    if (_bmiValue == null || (bmi - _bmiValue!).abs() > 0.001) {
      setState(() => _bmiValue = bmi);
    }
  }

  String _bmiCategoryThai(double bmi) {
    if (bmi < 18.5) return 'ผอม';
    if (bmi < 23.0) return 'ปกติ';
    if (bmi < 25.0) return 'ท้วม';
    if (bmi < 30.0) return 'อ้วน';
    return 'อ้วนมาก';
  }

  @override
  void dispose() {
    _weightCtrl.removeListener(_recalcBMI);
    _heightCtrl.removeListener(_recalcBMI);

    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _weightCtrl.dispose();
    _heightCtrl.dispose();
    _bpCtrl.dispose();
    _tempCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bmiText = _bmiValue == null ? '-' : _bmiValue!.toStringAsFixed(2);
    final bmiCate = _bmiValue == null
        ? 'กรอกน้ำหนักและส่วนสูงเพื่อคำนวณ'
        : _bmiCategoryThai(_bmiValue!);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Herbal Steam Care',
          style: TextStyle(fontSize: 24, color: Colors.white),
        ),
        backgroundColor: const Color.fromARGB(255, 2, 90, 6),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),
              const Text(
                'ส่วนที่ 1  ข้อมูลด้านสุขภาพ',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),

              _buildField(
                label: 'ชื่อ - สกุล',
                controller: _nameCtrl,
                keyboardType: TextInputType.name,
              ),

              // อายุ + เพศ (Dropdown)
              Row(
                children: [
                  Expanded(
                    child: _buildField(
                      label: 'อายุ (ปี)',
                      controller: _ageCtrl,
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: _buildGenderDropdown()),
                ],
              ),

              // น้ำหนัก + ส่วนสูง
              Row(
                children: [
                  Expanded(
                    child: _buildField(
                      label: 'น้ำหนัก (กก.)',
                      controller: _weightCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildField(
                      label: 'ส่วนสูง (ซม.)',
                      controller: _heightCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                    ),
                  ),
                ],
              ),

              // การ์ด BMI
              _buildBmiCard(bmiText: bmiText, category: bmiCate),

              _buildField(
                label: 'ความดันโลหิต (เช่น 120/80)',
                controller: _bpCtrl,
              ),
              _buildField(
                label: 'อุณหภูมิร่างกาย (°C)',
                controller: _tempCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
              ),

              const SizedBox(height: 24),
              const Text(
                'ส่วนที่ 2  ข้อมูลด้านความพร้อมของร่างกายเบื้องต้น',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),

              // ✅ 21 การ์ด สร้างอัตโนมัติ (ใช้ SegmentedButton แทน Radio)
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _screeningItems.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final qNo = index + 1; // 1..21
                  return _buildYesNoCard(
                    title: _screeningItems[index],
                    value: _answers[qNo], // 'yes'/'no'/null
                    onChanged: (v) {
                      setState(() {
                        _answers[qNo] = v;
                      });
                    },
                  );
                },
              ),

              const SizedBox(height: 24),

              SizedBox(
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
                    // ตัวอย่าง: ดูคำตอบทั้งหมด
                    // debugPrint(_answers.toString());

                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const NextPage()),
                    );
                  },
                  child: const Text(
                    'คำนวณผลการคัดกรอง',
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

  // ====== Widgets ======

  Widget _buildBmiCard({required String bmiText, required String category}) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'ดัชนีมวลกาย (BMI)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Text('ค่า BMI:', style: TextStyle(fontSize: 16)),
                const SizedBox(width: 10),
                Text(
                  bmiText,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text('สถานะ: $category', style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 6),
            const Text(
              'สูตร: BMI = น้ำหนัก(กก.) ÷ (ส่วนสูง(ม.)²)',
              style: TextStyle(fontSize: 13, color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }

  // ✅ การ์ด Yes/No แบบ SegmentedButton (แนวนอน)
  Widget _buildYesNoCard({
    required String title,
    required String? value, // 'yes' / 'no' / null
    required ValueChanged<String?> onChanged,
  }) {
    final selected = value == null ? <String>{} : <String>{value};

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            Align(
              alignment: Alignment.centerRight,
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'yes', label: Text('ใช่')),
                  ButtonSegment(value: 'no', label: Text('ไม่ใช่')),
                ],

                // ✅ เพิ่มบรรทัดนี้เพื่อให้ selected ว่างได้
                emptySelectionAllowed: true,

                selected: selected,
                onSelectionChanged: (newSelection) {
                  onChanged(newSelection.isEmpty ? null : newSelection.first);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGenderDropdown() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        initialValue: _selectedGender,
        items: _genderItems
            .map((g) => DropdownMenuItem<String>(value: g, child: Text(g)))
            .toList(),
        onChanged: (value) => setState(() => _selectedGender = value),
        decoration: InputDecoration(
          labelText: 'เพศ',
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  Widget _buildField({
    required String label,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}

class NextPage extends StatelessWidget {
  const NextPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('หน้าถัดไป'),
        backgroundColor: const Color.fromARGB(255, 2, 90, 6),
      ),
      body: const Center(child: Text('หน้านี้ไว้แสดงผล/ขั้นตอนถัดไป')),
    );
  }
}
