import 'package:flutter/material.dart';
import 'package:herbalsteam_care/mqtt_service.dart'; // Import MQTT Service
import 'package:herbalsteam_care/status_page.dart'; // Import Status Page
import 'package:url_launcher/url_launcher.dart'; // Import url_launcher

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

  // ✅ (NEW) key สำหรับ “การ์ดสรุปผลการเลือก” เพื่อเลื่อนลงไปหาได้ถูกต้อง
  final _confirmCardKey = GlobalKey();

  // เลือกบุคคล
  int _selectedPerson = 1; // 1 = บุคคลที่ 1, 2 = บุคคลที่ 2

  // =========================
  // ✅ สถานะผลประเมิน + เหตุผลไม่ผ่าน (แบบรายการ)
  // =========================
  bool? _evaluationPass; // null = ยังไม่ประเมิน, true/false = ผลประเมิน
  String _failReason = '';

  // =========================
  // ✅ ผลสรุปหลัง “ยืนยันผลการเลือก”
  // =========================
  bool _showConfirmCard = false;
  String _personSendValue = ''; // "1" or "2"
  String _timePlanSendValue = ''; // "1" or "2" or "3"
  String _sentPayloadText = ''; // เช่น "1 - 3" แสดงสีน้ำเงิน (เมื่อกดส่งข้อมูล)
  // =========================
  // ✅ MQTT State
  // =========================
  final _mqttService = MqttService();
  String _mqttBroker = '10.248.159.50'; // Default broker
  int _mqttPort = 9001; // Default WebSocket port
  String _mqttCheckStatus = "Disconnected";
  Color _mqttStatusColor = Colors.red;

  @override
  void initState() {
    super.initState();
    _weightCtrl.addListener(_recalcBMI);
    _heightCtrl.addListener(_recalcBMI);
    
    // Listen to MQTT status changes
    _mqttService.statusStream.listen((status) {
      if (!mounted) return;
      setState(() {
        _mqttCheckStatus = status;
        if (status == "Connected") {
          _mqttStatusColor = Colors.green;
        } else if (status.startsWith("Connecting")) {
            _mqttStatusColor = Colors.orange;
        } else {
          _mqttStatusColor = Colors.red;
        }
      });
    });
    
    // Auto-connect on start
    _connectMQTT();
  }

  void _connectMQTT() {
    if (_mqttService.isConnected) {
        _mqttService.disconnect();
    }
    _mqttService.connect(_mqttBroker, _mqttPort);
  }

  void _showMqttSettingsDialog() {
    final ipCtrl = TextEditingController(text: _mqttBroker);
    final portCtrl = TextEditingController(text: _mqttPort.toString());

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("ตั้งค่า MQTT Broker"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: ipCtrl,
                decoration: const InputDecoration(labelText: "Broker IP"),
              ),
              TextField(
                controller: portCtrl,
                decoration: const InputDecoration(labelText: "Port (WebSocket)"),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("ยกเลิก"),
            ),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _mqttBroker = ipCtrl.text.trim();
                  _mqttPort = int.tryParse(portCtrl.text.trim()) ?? 9001;
                });
                _connectMQTT();
                Navigator.pop(context);
              },
              child: const Text("บันทึก & เชื่อมต่อ"),
            ),
          ],
        );
      },
    );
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

  // ====== ตรวจครบส่วนที่ 1 ======
  bool _hasBasicInfoComplete() {
    return _nameCtrl.text.trim().isNotEmpty &&
        _ageCtrl.text.trim().isNotEmpty &&
        _selectedGender != null &&
        _weightCtrl.text.trim().isNotEmpty &&
        _heightCtrl.text.trim().isNotEmpty &&
        _bpCtrl.text.trim().isNotEmpty &&
        _tempCtrl.text.trim().isNotEmpty;
  }

  // ====== ต้องเลือกคำตอบครบ 1–21 ======
  bool _hasAllAnswersSelected() {
    for (int i = 1; i <= 21; i++) {
      if (_answers[i] == null) return false;
    }
    return true;
  }

  // ====== คืนรายการข้อ 1–20 ที่ตอบ “ใช่” ======
  List<int> _yesQuestions1to20() {
    final List<int> list = [];
    for (int i = 1; i <= 20; i++) {
      if (_answers[i] == 'yes') list.add(i);
    }
    return list;
  }

  // ====== กดปุ่มประเมินผล ======
  void _onEvaluate() {
    if (!_hasBasicInfoComplete()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'กรุณากรอกข้อมูล "ส่วนที่ 1" ให้ครบทุกช่องก่อนประเมินผล',
          ),
        ),
      );
      return;
    }

    if (_bmiValue == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'กรุณากรอกน้ำหนักและส่วนสูงให้ถูกต้อง เพื่อคำนวณ BMI ก่อนประเมินผล',
          ),
        ),
      );
      return;
    }

    if (!_hasAllAnswersSelected()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'กรุณาตอบแบบคัดกรอง "ส่วนที่ 2" ให้ครบทุกข้อ (1–21) ก่อนประเมินผล',
          ),
        ),
      );
      return;
    }

    final bool failByBmi = _bmiValue! > 40.0;
    final yesList = _yesQuestions1to20();
    final bool failByYes1to20 = yesList.isNotEmpty;

    final bool pass = (!failByBmi) && (!failByYes1to20);

    final List<String> reasons = [];
    if (failByBmi) {
      reasons.add('BMI มากกว่า 40 (BMI = ${_bmiValue!.toStringAsFixed(2)})');
    }
    if (failByYes1to20) {
      reasons.add('ข้อ 1–20 มีการตอบ “ใช่” ในข้อ: ${yesList.join(', ')}');
    }

    int? autoTimePlan;
    if (pass) {
      final age = int.tryParse(_ageCtrl.text.trim());
      final q21 = _answers[21];
      final bool ageOver70 = (age != null && age > 70);

      if (ageOver70 || q21 == 'yes') {
        autoTimePlan = 1;
      } else if (q21 == 'no') {
        autoTimePlan = 2;
      }
    }

    setState(() {
      _evaluationPass = pass;
      _failReason = reasons.join('\n');
      _showAfterEvaluate = true;

      // รีเซ็ตผลยืนยันเดิมทุกครั้งที่ประเมินใหม่
      _showConfirmCard = false;
      _sentPayloadText = '';
      _personSendValue = '';
      _timePlanSendValue = '';

      if (autoTimePlan != null) {
        _selectedTimePlan = autoTimePlan;
      }
    });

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

  // =========================
  // ✅ กดปุ่ม “ยืนยันผลการเลือก”
  // =========================
  void _onConfirmSelection() {
    if (_evaluationPass != true) return;

    if (_selectedProgram == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('กรุณาเลือกโปรแกรมใน "ส่วนที่ 4" ก่อน')),
      );
      return;
    }

    if (_selectedTimePlan == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('กรุณาเลือกระยะเวลาใน "ส่วนที่ 5" ก่อน')),
      );
      return;
    }

    final plan = _timePlanDetail(_selectedTimePlan!);
    if (plan == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('ไม่พบแผนเวลา (ส่วนที่ 5)')));
      return;
    }

    setState(() {
      _personSendValue = (_selectedPerson == 1) ? '1' : '2';
      _timePlanSendValue = plan.value;

      _showConfirmCard = true;
      _sentPayloadText = ''; // reset ทุกครั้งที่ยืนยันใหม่
    });

    // ✅ เลื่อนลงไปหา “การ์ดสรุปผลการเลือก” (ไม่ใช่ _afterEvaluateKey)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _confirmCardKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOut,
          alignment: 0.1,
        );
      }
    });
  }

  // =========================
  // ✅ รายละเอียดแผนเวลา (ส่วนที่ 5)
  // =========================
  _TimePlan? _timePlanDetail(int selected) {
    switch (selected) {
      case 1:
        return const _TimePlan(
          value: '1',
          title: 'ลูกค้าอบไอน้ำครั้งแรก / อ้วน / อายุมาก',
          line2: 'ระยะเวลาอบไอน้ำ/(เวลาพัก) นาที',
          line3: '5/(3)   5/(3)   10/(5)   10/(5)',
        );
      case 2:
        return const _TimePlan(
          value: '2',
          title: 'ลูกค้าอบไอน้ำครั้งแรก / ร่างกายพร้อมสำหรับอบไอน้ำ',
          line2: 'ระยะเวลาอบไอน้ำ/(เวลาพัก) นาที',
          line3: '10/(5)   10/(5)   10/(5)',
        );
      case 3:
        return const _TimePlan(
          value: '3',
          title: 'ลูกค้าอบไอน้ำเป็นประจำ / ร่างกายพร้อมสำหรับอบไอน้ำ',
          line2: 'ระยะเวลาอบไอน้ำ/(เวลาพัก) นาที',
          line3: '15/(5)   15/(5)',
        );
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bmiText = _bmiValue == null ? '-' : _bmiValue!.toStringAsFixed(2);
    final bmiCate = _bmiValue == null
        ? 'กรอกน้ำหนักและส่วนสูงเพื่อคำนวณ'
        : _bmiCategoryThai(_bmiValue!);

    return Scaffold(
      appBar: AppBar(
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Herbal Steam Care',
          style: TextStyle(fontSize: 24, color: Colors.white),
        ),
        backgroundColor: kPrimary,
        actions: [
          // MQTT Request Status Indicator
          Container(
             margin: const EdgeInsets.symmetric(horizontal: 8),
             padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
             decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(12)
             ),
             child: Row(
               children: [
                 Icon(Icons.circle, color: _mqttStatusColor, size: 14),
                 const SizedBox(width: 6),
                 Text(
                   _mqttCheckStatus, 
                   style: const TextStyle(fontSize: 12, color: Colors.white)
                 ),
               ],
             )
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: "ตั้งค่า MQTT",
            onPressed: _showMqttSettingsDialog,
          )
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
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

              if (_showAfterEvaluate) ...[
                Container(key: _afterEvaluateKey),

                _sectionCard(
                  title: 'ส่วนที่ 3  ผลการคัดกรองสุขภาพ',
                  child: Column(
                    children: [
                      _buildResultCardPass(
                        isSelected: _evaluationPass == true,
                        enabled: _evaluationPass == true,
                      ),
                      const SizedBox(height: 10),
                      _buildResultCardFail(
                        isSelected: _evaluationPass == false,
                        enabled: _evaluationPass == false,
                        reason: _evaluationPass == false ? _failReason : '',
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                if (_evaluationPass == true) ...[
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
                      onPressed: _onConfirmSelection,
                      child: const Text(
                        'ยืนยันผลการเลือก',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),

                  if (_showConfirmCard) ...[
                    const SizedBox(height: 14),

                    // ✅ จุดยึดสำหรับเลื่อน (ให้เลื่อนมาหาการ์ดสรุปถูกต้อง)
                    Container(key: _confirmCardKey),

                    _buildConfirmResultCard(),
                  ],
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  // =========================
  // ✅ Card แสดงผล + ปุ่ม ส่งข้อมูล/ยกเลิก
  // =========================
  Widget _buildConfirmResultCard() {
    final personText = (_selectedPerson == 1)
        ? 'บุคคลที่ 1 / ห้องที่ 1'
        : 'บุคคลที่ 2 / ห้องที่ 2';

    final plan = (_selectedTimePlan == null)
        ? null
        : _timePlanDetail(_selectedTimePlan!);

    return Card(
      color: kCardBg,
      elevation: 2.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: kBorder, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'สรุปผลการเลือก',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),

            Text(
              'ส่วนที่ 1: $personText',
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),

            const Text(
              'ส่วนที่ 2: แผนเวลาอบไอน้ำสมุนไพรที่เลือก',
              style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),

            if (plan != null)
              _miniBox(title: plan.title, line2: plan.line2, line3: plan.line3)
            else
              const Text(
                '- ยังไม่ได้เลือกแผนเวลา',
                style: TextStyle(fontSize: 14, color: Colors.black54),
              ),

            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kPrimary2,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () {
                      final personValue = (_selectedPerson == 1) ? '1' : '2';
                      final timeValue = plan?.value ?? '';
                      final payload = '$personValue,$timeValue';

                      // Send MQTT
                      _mqttService.publish("home/timer/esp32_1/set", payload);

                      setState(() {
                        _personSendValue = personValue;
                        _timePlanSendValue = timeValue;
                        _sentPayloadText = payload;
                      });

                      // นำทางไปหน้า Status Page (เปิด Tab ใหม่)
                      final Uri url = Uri.parse('/status'); 
                      launchUrl(url, webOnlyWindowName: '_blank');
                    },
                    child: const Text(
                      'ส่งข้อมูล',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red.shade700,
                      side: BorderSide(color: Colors.red.shade300),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () {
                      setState(() {
                        _showConfirmCard = false;
                        _sentPayloadText = '';
                        _personSendValue = '';
                        _timePlanSendValue = '';
                      });
                    },
                    child: const Text(
                      'ยกเลิก',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),

            if (_sentPayloadText.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'ข้อมูลที่ส่ง: $_sentPayloadText',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _miniBox({
    required String title,
    required String line2,
    required String line3,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FBF9),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: kBorder, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            line2,
            style: const TextStyle(fontSize: 13.5, color: Colors.black54),
          ),
          const SizedBox(height: 4),
          Text(
            line3,
            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold),
          ),
        ],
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

  Widget _buildResultCardPass({
    required bool isSelected,
    required bool enabled,
  }) {
    final iconColor = enabled ? Colors.green.shade700 : Colors.grey.shade400;
    final textColor = enabled ? Colors.black : Colors.black38;

    return Card(
      color: kCardBg,
      elevation: enabled ? 3 : 0.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: enabled ? Colors.green.shade700 : kBorder,
          width: enabled ? 2 : 1,
        ),
      ),
      child: Opacity(
        opacity: enabled ? 1.0 : 0.45,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.verified, size: 30, color: iconColor),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'ผ่าน: เข้ารับการอบไอน้ำสมุนไพรได้',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResultCardFail({
    required bool isSelected,
    required bool enabled,
    required String reason,
  }) {
    final iconColor = enabled ? Colors.red.shade700 : Colors.grey.shade400;
    final titleColor = enabled ? Colors.black : Colors.black38;

    final List<String> lines = reason
        .split('\n')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    return Card(
      color: kCardBg,
      elevation: enabled ? 3 : 0.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: enabled ? Colors.red.shade700 : kBorder,
          width: enabled ? 2 : 1,
        ),
      ),
      child: Opacity(
        opacity: enabled ? 1.0 : 0.45,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.error, size: 30, color: iconColor),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ไม่ผ่าน: ไม่แนะนำให้เข้ารับการอบไอน้ำสมุนไพร',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.bold,
                        color: titleColor,
                      ),
                    ),
                    if (enabled) ...[
                      const SizedBox(height: 8),
                      const Text(
                        'เหตุผลที่ไม่ผ่าน:',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ...lines.map(
                        (t) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('• ', style: TextStyle(fontSize: 14)),
                              Expanded(
                                child: Text(
                                  t,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Colors.black54,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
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
                onSelectionChanged: (newSelection) =>
                    onChanged(newSelection.isEmpty ? null : newSelection.first),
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

// =========================
// ✅ model ย่อยสำหรับแผนเวลา
// =========================
class _TimePlan {
  final String value; // "1"/"2"/"3" สำหรับส่ง
  final String title;
  final String line2;
  final String line3;

  const _TimePlan({
    required this.value,
    required this.title,
    required this.line2,
    required this.line3,
  });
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
