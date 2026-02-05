import 'package:flutter/material.dart';

class Inputdata extends StatefulWidget {
  const Inputdata({super.key});

  @override
  State<Inputdata> createState() => _InputdataState();
}

class _InputdataState extends State<Inputdata> {
  // =========================
  // ✅ ชุดสีงานสาธารณสุข (ชัดขึ้น)
  // =========================
  static const Color kPrimary = Color.fromARGB(255, 2, 90, 6); // เขียวเข้ม
  static const Color kPrimary2 = Color.fromARGB(255, 2, 118, 6); // เขียวปุ่ม
  static const Color kSectionBg = Color(0xFFF1F8F4); // พื้นหลัง section
  static const Color kCardBg = Color(0xFFFFFFFF); // การ์ดย่อยพื้นขาว
  static const Color kBorder = Color(0xFFB7E0C4); // ขอบเขียวอ่อน
  static const Color kHeaderText = Colors.white;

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

  final Map<int, String?> _answers = {};

  // ====== ส่วนที่ 4: เลือกโปรแกรม (radio) ======
  int? _selectedProgram;

  // ====== ส่วนที่ 5: เลือกระยะเวลา (radio) ======
  int? _selectedTimePlan;

  // ✅ แสดงส่วนที่ 3-5 หลังประเมินผล
  bool _showAfterEvaluate = false;
  final _afterEvaluateKey = GlobalKey();

  // เพิ่มตัวแปรเก็บคนที่เลือก (ใน _InputdataState)
  int _selectedPerson = 1; // 1 = บุคคลที่ 1, 2 = บุคคลที่ 2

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

  // ====== ส่วนที่ 3: ประเมินผล ======
  bool _hasBasicInfoComplete() {
    return _nameCtrl.text.trim().isNotEmpty &&
        _ageCtrl.text.trim().isNotEmpty &&
        _selectedGender != null &&
        _weightCtrl.text.trim().isNotEmpty &&
        _heightCtrl.text.trim().isNotEmpty &&
        _bpCtrl.text.trim().isNotEmpty &&
        _tempCtrl.text.trim().isNotEmpty;
  }

  bool _hasAnyYesInSection2() {
    return _answers.values.any((v) => v == 'yes');
  }

  void _onEvaluate() {
    setState(() => _showAfterEvaluate = true);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _afterEvaluateKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOut,
          alignment: 0.05,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final bmiText = _bmiValue == null ? '-' : _bmiValue!.toStringAsFixed(2);
    final bmiCate = _bmiValue == null
        ? 'กรอกน้ำหนักและส่วนสูงเพื่อคำนวณ'
        : _bmiCategoryThai(_bmiValue!);

    final bool pass = _hasBasicInfoComplete() && !_hasAnyYesInSection2();
    final String failReason = 'เพราะ......................................';

    return Scaffold(
      appBar: AppBar(
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Herbal Steam Care',
          style: TextStyle(fontSize: 24, color: Colors.white),
        ),
        backgroundColor: kPrimary,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // =========================
              // ✅ เลือกบุคคล (อยู่บนสุด)
              // =========================
              Row(
                children: [
                  Expanded(
                    child: _personSelectCard(
                      title: 'บุคคลที่ 1',
                      selected: _selectedPerson == 1,
                      onTap: () => setState(() => _selectedPerson = 1),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _personSelectCard(
                      title: 'บุคคลที่ 2',
                      selected: _selectedPerson == 2,
                      onTap: () => setState(() => _selectedPerson = 2),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // =========================
              // ✅ ส่วนที่ 1
              // =========================
              _sectionCard(
                title: 'ส่วนที่ 1  ข้อมูลด้านสุขภาพ',
                child: Column(
                  children: [
                    _buildField(
                      label: 'ชื่อ - สกุล',
                      controller: _nameCtrl,
                      keyboardType: TextInputType.name,
                    ),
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
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // =========================
              // ✅ ส่วนที่ 2
              // =========================
              _sectionCard(
                title: 'ส่วนที่ 2  ข้อมูลด้านความพร้อมของร่างกายเบื้องต้น',
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _screeningItems.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final qNo = index + 1;
                    return _buildYesNoCard(
                      title: _screeningItems[index],
                      value: _answers[qNo],
                      onChanged: (v) => setState(() => _answers[qNo] = v),
                    );
                  },
                ),
              ),

              const SizedBox(height: 16),

              // =========================
              // ✅ ปุ่มประเมินผล
              // =========================
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color.fromARGB(255, 2, 89, 143),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _onEvaluate,
                  icon: const Icon(Icons.fact_check_outlined),
                  label: const Text(
                    'ประเมินผลการคัดกรอง',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // =========================
              // ✅ ส่วนท้าย: 3,4,5
              // =========================
              if (_showAfterEvaluate) ...[
                Container(key: _afterEvaluateKey),

                _sectionCard(
                  title: 'ส่วนที่ 3  ผลการคัดกรองสุขภาพ',
                  child: Column(
                    children: [
                      _buildResultCardPass(isSelected: pass),
                      const SizedBox(height: 10),
                      _buildResultCardFail(
                        isSelected: !pass,
                        reason: failReason,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // =========================
                // ✅ ส่วนที่ 4 (แก้เป็น RadioGroup)
                // =========================
                _sectionCard(
                  title: 'ส่วนที่ 4  การเลือกโปรแกรมรับบริการ',
                  child: RadioGroup<int>(
                    groupValue: _selectedProgram,
                    onChanged: (v) => setState(() => _selectedProgram = v),
                    child: Column(
                      children: [
                        _buildRadioCardV2(
                          value: 1,
                          title: 'การบริบาลหญิงหลังคลอดด้วยการอบไอน้ำสมุนไพร',
                          lines: const [
                            '* คลอดปกติ สามารถทําการอบไอน้ำสมุนไพรได้ในช่วงหลังคลอด 7-30 วัน',
                            '* ผ่าตัดคลอด ทําการอบไอน้ำสมุนไพรได้ในช่วงหลังคลอดเกิน 1 เดือน (แผลผ่าตัดหายแล้ว)',
                          ],
                        ),
                        _buildRadioCardV2(
                          value: 2,
                          title: 'การอบไอน้ำสมุนไพรเพื่อการผ่อนคลาย',
                        ),
                        _buildRadioCardV2(
                          value: 3,
                          title:
                              'การอบไอน้ำสมุนไพรเพื่อผ่อนคลายระบบทางเดินหายใจ',
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                // =========================
                // ✅ ส่วนที่ 5 (แก้เป็น RadioGroup)
                // =========================
                _sectionCard(
                  title:
                      'ส่วนที่ 5  เลือกระยะเวลาการอบไอน้ำสมุนไพร (รวมเวลาการอบไอน้ำ 30 นาที)',
                  child: RadioGroup<int>(
                    groupValue: _selectedTimePlan,
                    onChanged: (v) => setState(() => _selectedTimePlan = v),
                    child: Column(
                      children: [
                        _buildTimePlanCardV2(
                          value: 1,
                          line1: 'ลูกค้าอบไอน้ำครั้งแรก / อ้วน / อายุมาก',
                          line2: 'ระยะเวลาอบไอน้ำ/(เวลาพัก) นาที',
                          line3: '5/(3)   5/(3)   10/(5)   10/(5)',
                        ),
                        _buildTimePlanCardV2(
                          value: 2,
                          line1:
                              'ลูกค้าอบไอน้ำครั้งแรก / ร่างกายพร้อมสำหรับอบไอน้ำ',
                          line2: 'ระยะเวลาอบไอน้ำ/(เวลาพัก) นาที',
                          line3: '10/(5)   10/(5)   10/(5)',
                        ),
                        _buildTimePlanCardV2(
                          value: 3,
                          line1:
                              'ลูกค้าอบไอน้ำเป็นประจำ / ร่างกายพร้อมสำหรับอบไอน้ำ',
                          line2: 'ระยะเวลาอบไอน้ำ/(เวลาพัก) นาที',
                          line3: '15/(5)   15/(5)',
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color.fromARGB(255, 2, 89, 143),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const NextPage()),
                      );
                    },
                    child: const Text(
                      'ยืนยันผลการเลือก',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // =========================
  // ✅ Section Container
  // =========================
  Widget _sectionCard({required String title, required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: kSectionBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorder, width: 1.2),
        boxShadow: const [
          BoxShadow(
            blurRadius: 10,
            offset: Offset(0, 6),
            color: Color(0x1A000000),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: const BoxDecoration(
              color: Color.fromARGB(255, 67, 142, 71),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: kHeaderText,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
            child: child,
          ),
        ],
      ),
    );
  }

  // =========================================================
  // ✅ (แก้แล้ว) Radio card V2: ไม่ใช้ groupValue/onChanged แล้ว
  // =========================================================
  Widget _buildRadioCardV2({
    required int value,
    required String title,
    List<String> lines = const [],
  }) {
    return Card(
      color: kCardBg,
      elevation: 1.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: kBorder, width: 1),
      ),
      child: RadioListTile<int>(
        value: value,
        controlAffinity: ListTileControlAffinity.trailing,
        title: Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        subtitle: lines.isEmpty
            ? null
            : Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: lines
                      .map(
                        (t) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            t,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.black87,
                              height: 1.35,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
      ),
    );
  }

  // =========================================================
  // ✅ (แก้แล้ว) TimePlan card V2: ไม่ใช้ groupValue/onChanged แล้ว
  // =========================================================
  Widget _buildTimePlanCardV2({
    required int value,
    required String line1,
    required String line2,
    required String line3,
  }) {
    return Card(
      color: kCardBg,
      elevation: 1.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: kBorder, width: 1),
      ),
      child: RadioListTile<int>(
        value: value,
        controlAffinity: ListTileControlAffinity.trailing,
        title: Text(
          line1,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                line2,
                style: const TextStyle(fontSize: 14, color: Colors.black54),
              ),
              const SizedBox(height: 6),
              Text(
                line3,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResultCardPass({required bool isSelected}) {
    return Card(
      color: kCardBg,
      elevation: isSelected ? 3 : 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected ? Colors.green.shade700 : kBorder,
          width: isSelected ? 2 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.verified, size: 30, color: Colors.green.shade700),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'ผ่าน: เข้ารับการอบไอน้ำสมุนไพรได้',
                style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultCardFail({
    required bool isSelected,
    required String reason,
  }) {
    return Card(
      color: kCardBg,
      elevation: isSelected ? 3 : 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected ? Colors.red.shade700 : kBorder,
          width: isSelected ? 0.8 : 0.8,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error, size: 30, color: Colors.red.shade400),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'ไม่ผ่าน: ไม่แนะนำให้เข้ารับการอบไอน้ำสมุนไพร',
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    reason,
                    style: const TextStyle(
                      fontSize: 14,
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
    );
  }

  Widget _buildBmiCard({required String bmiText, required String category}) {
    return Card(
      color: kCardBg,
      elevation: 1.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: kBorder, width: 1),
      ),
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

  Widget _buildYesNoCard({
    required String title,
    required String? value,
    required ValueChanged<String?> onChanged,
  }) {
    final selected = value == null ? <String>{} : <String>{value};

    return Card(
      color: kCardBg,
      elevation: 1.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: kBorder, width: 1),
      ),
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

  Widget _personSelectCard({
    required String title,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Card(
        color: selected ? const Color(0xFFE6F4EA) : kCardBg,
        elevation: selected ? 3 : 1.5,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected ? kPrimary2 : kBorder,
            width: selected ? 2 : 1,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          child: Row(
            children: [
              Icon(Icons.person, color: selected ? kPrimary2 : Colors.black54),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (selected) Icon(Icons.check_circle, color: kPrimary2),
            ],
          ),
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
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'ส่งผลการเลือกโปรแกรม',
          style: TextStyle(fontSize: 24, color: Colors.white),
        ),
        backgroundColor: const Color.fromARGB(255, 2, 90, 6),
      ),
      body: const Center(child: Text('หน้านี้ไว้แสดงผล/ขั้นตอนถัดไป')),
    );
  }
}
