import 'dart:async';
import 'package:flutter/material.dart';
import 'package:herbalsteam_care/mqtt_service.dart';

class StatusPage extends StatefulWidget {
  final MqttService mqttService;
  final String sentPayload; // ข้อมูลที่ส่งไป เช่น "1,2"

  const StatusPage({
    super.key,
    required this.mqttService,
    required this.sentPayload,
  });

  @override
  State<StatusPage> createState() => _StatusPageState();
}

class _StatusPageState extends State<StatusPage> {
  // =========================
  // ✅ ชุดสี
  // =========================
  static const Color kPrimary = Color.fromARGB(255, 2, 90, 6);
  static const Color kCardBg = Color(0xFFFFFFFF);
  static const Color kBorder = Color(0xFFB7E0C4);

  // =========================
  // สถานะตู้อบ (ฝั่งแอปนับเอง)
  // =========================
  int _cabinet1Seconds = 0;
  int _cabinet2Seconds = 0;

  bool _cabinet1Active = false;
  bool _cabinet2Active = false;

  bool _cabinet1Paused = false;
  bool _cabinet2Paused = false;

  Timer? _countdownTimer;

  // อุณหภูมิจากเซ็นเซอร์
  String _temperature = '--.-';

  // การตั้งค่า MQTT
  String _mqttBroker = "192.168.1.100"; 
  int _mqttPort = 9001; 

  // MQTT Topic
  final String _publishTopic = 'home/timer/esp32_1/set';
  final String _tempTopic = 'home/timer/esp32_1/temp';
  final String _syncTopic = 'home/timer/esp32_1/sync'; // topic รับ sync

  // MQTT Subscription
  StreamSubscription<Map<String, String>>? _mqttSubscription;

  // MQTT Status
  String _mqttStatus = '';
  Color _mqttStatusColor = Colors.grey;
  StreamSubscription<String>? _statusSubscription;

  // Debug payload
  String _lastSyncPayload = '';

  @override
  void initState() {
    super.initState();

    // Listen สถานะ MQTT
    _statusSubscription = widget.mqttService.statusStream.listen((status) {
      if (!mounted) return;
      setState(() {
        _mqttStatus = status;
        if (status == "Connected") {
          _mqttStatusColor = Colors.green;
        } else if (status.startsWith("Connecting")) {
          _mqttStatusColor = Colors.orange;
        } else {
          _mqttStatusColor = Colors.red;
        }
      });
    });

    // อัปเดตสถานะเริ่มต้น
    if (widget.mqttService.isConnected) {
      _mqttStatus = "Connected";
      _mqttStatusColor = Colors.green;
      _subscribeToTopics();
    } else {
      // พยายามเชื่อมต่ออัตโนมัติเมื่อเปิดแท็บใหม่
      _connectMQTT();
    }

    // Listen ข้อความที่รับจาก MQTT
    _mqttSubscription = widget.mqttService.messageStream.listen((data) {
      if (!mounted) return;
      final topic = data['topic'] ?? '';
      final message = data['message'] ?? '';

      if (topic == _tempTopic) {
        setState(() {
          _temperature = message;
        });
      } else if (topic == _syncTopic) {
        _handleSyncPayload(message);
      }
    });

    // เริ่ม Timer นับถอยหลังในแอปเอง (1 วินาที)
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        if (_cabinet1Active && !_cabinet1Paused && _cabinet1Seconds > 0) {
          _cabinet1Seconds--;
          if (_cabinet1Seconds == 0) _cabinet1Active = false;
        }
        if (_cabinet2Active && !_cabinet2Paused && _cabinet2Seconds > 0) {
          _cabinet2Seconds--;
          if (_cabinet2Seconds == 0) _cabinet2Active = false;
        }
      });
    });
  }

  void _connectMQTT() {
    if (widget.mqttService.isConnected) {
      widget.mqttService.disconnect();
    }
    widget.mqttService.connect(_mqttBroker, _mqttPort).then((_) {
       if (widget.mqttService.isConnected) {
         _subscribeToTopics();
       }
    });
  }

  void _subscribeToTopics() {
    widget.mqttService.subscribe(_tempTopic);
    widget.mqttService.subscribe(_syncTopic);
  }

  void _showMqttSettingsDialog() {
    final ipCtrl = TextEditingController(text: _mqttBroker);
    final portCtrl = TextEditingController(text: _mqttPort.toString());

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("ตั้งค่า MQTT Broker (Status Page)"),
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

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _mqttSubscription?.cancel();
    _statusSubscription?.cancel();
    super.dispose();
  }

  /// นำ Payload จาก ESP32 SYNC มาอัปเดตแอป ให้ตรงกันเสมอ
  /// Format: SYNC,1,<phase1>,<sec1>,2,<phase2>,<sec2>
  void _handleSyncPayload(String payload) {
    try {
      final parts = payload.split(',');
      if (parts.isEmpty || parts[0] != 'SYNC') return;

      int? phase1;
      int? sec1;
      int? phase2;
      int? sec2;

      // Expected format:
      // SYNC,1,<phase1>,<sec1>,2,<phase2>,<sec2>
      if (parts.length >= 7 && parts[1] == '1' && parts[4] == '2') {
        phase1 = int.tryParse(parts[2]);
        sec1 = int.tryParse(parts[3]);
        phase2 = int.tryParse(parts[5]);
        sec2 = int.tryParse(parts[6]);
      }
      // Backward-compatible fallback for old malformed firmware payload:
      // SYNC,1,<phase1>,<sec1>,<phase2>,2,<sec2>,...
      else if (parts.length >= 7 && parts[1] == '1' && parts[5] == '2') {
        phase1 = int.tryParse(parts[2]);
        sec1 = int.tryParse(parts[3]);
        phase2 = int.tryParse(parts[4]);
        sec2 = int.tryParse(parts[6]);
      } else {
        return;
      }

      if (phase1 == null || sec1 == null || phase2 == null || sec2 == null) {
        return;
      }

      setState(() {
        // ตู้ 1
        _cabinet1Seconds = sec1!;
        if (phase1 == 0) {
          _cabinet1Active = false;
          _cabinet1Paused = false;
        } else if (phase1 == 3) {
          _cabinet1Active = true;
          _cabinet1Paused = true;
        } else { // phase 1 หรือ 2
          _cabinet1Active = true;
          _cabinet1Paused = false;
        }

        // ตู้ 2
        _cabinet2Seconds = sec2!;
        if (phase2 == 0) {
          _cabinet2Active = false;
          _cabinet2Paused = false;
        } else if (phase2 == 3) {
          _cabinet2Active = true;
          _cabinet2Paused = true;
        } else {
          _cabinet2Active = true;
          _cabinet2Paused = false;
        }

        _lastSyncPayload = payload;
      });
    } catch (e) {
      print("Error parsing SYNC payload: $e");
    }
  }

  /// ส่งคำสั่ง Pause/Resume ผ่าน MQTT
  void _sendCommand(int cabinet, String command) {
    // command: "P" = Pause, "N" = Resume (นับต่อ)
    final payload = '$cabinet,$command';
    widget.mqttService.publish(_publishTopic, payload);

    // ปรับ state หน้าจอตัวเองไปพลางๆก่อน (รอ ESP32 ส่ง SYNC กลับมาคอนเฟิร์ม)
    setState(() {
      if (cabinet == 1) {
        _cabinet1Paused = (command == 'P');
      } else if (cabinet == 2) {
        _cabinet2Paused = (command == 'P');
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('ส่งคำสั่ง: $payload'),
        duration: const Duration(seconds: 1),
        backgroundColor: kPrimary,
      ),
    );
  }

  /// แปลงวินาทีเป็นข้อความ MM:SS (เพื่อความสวยงามในแอป)
  String _formatTime(int totalSeconds) {
    final minutes = (totalSeconds / 60).floor();
    final seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'สถานะตู้อบสมุนไพร',
          style: TextStyle(fontSize: 22, color: Colors.white),
        ),
        backgroundColor: kPrimary,
        actions: [
          // MQTT Status Indicator
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 8),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.circle, color: _mqttStatusColor, size: 14),
                const SizedBox(width: 6),
                Text(
                  _mqttStatus,
                  style: const TextStyle(fontSize: 12, color: Colors.white),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'ตั้งค่า MQTT',
            onPressed: _showMqttSettingsDialog,
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ข้อมูลที่ส่งไป
              _buildInfoCard(),
              const SizedBox(height: 16),

              // อุณหภูมิ
              _buildTemperatureCard(),
              const SizedBox(height: 16),

              // ตู้อบ 1
              _buildCabinetCard(
                cabinetNumber: 1,
                isActive: _cabinet1Active,
                isPaused: _cabinet1Paused,
                secondsRemaining: _cabinet1Seconds,
              ),
              const SizedBox(height: 16),

              // ตู้อบ 2
              _buildCabinetCard(
                cabinetNumber: 2,
                isActive: _cabinet2Active,
                isPaused: _cabinet2Paused,
                secondsRemaining: _cabinet2Seconds,
              ),

              const SizedBox(height: 16),
              // DEBUG 
              Center(
                child: Text(
                  'Debug Raw SYNC: $_lastSyncPayload',
                  style: const TextStyle(fontSize: 10, color: Colors.grey),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// การ์ดแสดงข้อมูลที่ส่งไป
  Widget _buildInfoCard() {
    return Card(
      color: const Color(0xFFF1F8F4),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: kBorder, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green.shade700, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'ส่งข้อมูลสำเร็จ',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Payload: ${widget.sentPayload}',
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.blue,
                      fontWeight: FontWeight.w600,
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

  /// การ์ดแสดงอุณหภูมิ
  Widget _buildTemperatureCard() {
    return Card(
      color: kCardBg,
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: kBorder, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.thermostat, color: Colors.orange.shade700, size: 32),
                const SizedBox(width: 10),
                const Text(
                  'อุณหภูมิเซ็นเซอร์',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '$_temperature °C',
              style: TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.bold,
                color: _getTemperatureColor(),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'รับข้อมูลจาก MQTT topic: $_tempTopic',
              style: const TextStyle(fontSize: 11, color: Colors.black45),
            ),
          ],
        ),
      ),
    );
  }

  /// สีอุณหภูมิตามค่า
  Color _getTemperatureColor() {
    final temp = double.tryParse(_temperature);
    if (temp == null) return Colors.grey;
    if (temp < 30) return Colors.blue;
    if (temp < 45) return Colors.green.shade700;
    if (temp < 60) return Colors.orange.shade700;
    return Colors.red.shade700;
  }

  /// การ์ดตู้อบ (1 หรือ 2) พร้อมแสดงเวลาที่เหลือ
  Widget _buildCabinetCard({
    required int cabinetNumber,
    required bool isActive,
    required bool isPaused,
    required int secondsRemaining,
  }) {
    String statusText;
    Color statusColor;
    IconData statusIcon;

    if (!isActive) {
      statusText = 'ไม่ได้ทำงาน';
      statusColor = Colors.grey.shade600;
      statusIcon = Icons.power_settings_new;
    } else if (isPaused) {
      statusText = 'หยุดชั่วคราว (Paused)';
      statusColor = Colors.orange.shade700;
      statusIcon = Icons.pause_circle_filled;
    } else {
      statusText = 'กำลังทำงาน';
      statusColor = Colors.green.shade700;
      statusIcon = Icons.play_circle_filled;
    }

    return Card(
      color: kCardBg,
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isPaused
              ? Colors.orange.shade300
              : isActive ? Colors.green.shade300 : kBorder,
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: kPrimary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      '$cabinetNumber',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ตู้อบสมุนไพร $cabinetNumber',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(statusIcon, color: statusColor, size: 20),
                          const SizedBox(width: 6),
                          Text(
                            statusText,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: statusColor,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // แสดงเวลาถอยหลัง (ตรงกลางการ์ดใหญ่ๆ)
            Center(
              child: Column(
                children: [
                  Text(
                    isActive ? _formatTime(secondsRemaining) : '--:--',
                    style: TextStyle(
                      fontSize: 54,
                      fontWeight: FontWeight.bold,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: isActive ? Colors.black87 : Colors.grey.shade300,
                    ),
                  ),
                  if (isActive)
                     Text(
                      '$secondsRemaining วินาที',
                      style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ปุ่ม Pause / Resume
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isPaused ? Colors.grey.shade400 : Colors.orange.shade600,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: isPaused
                        ? null
                        : () => _sendCommand(cabinetNumber, 'P'),
                    icon: const Icon(Icons.pause),
                    label: const Text(
                      'Pause',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isPaused ? Colors.green.shade600 : Colors.grey.shade400,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: isPaused
                        ? () => _sendCommand(cabinetNumber, 'N')
                        : null,
                    icon: const Icon(Icons.play_arrow),
                    label: const Text(
                      'Resume',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // แสดงคำสั่ง MQTT
            Center(
              child: Text(
                'MQTT: ${cabinetNumber},P = หยุด  |  ${cabinetNumber},N = เดินต่อ',
                style: const TextStyle(fontSize: 11, color: Colors.black45),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
