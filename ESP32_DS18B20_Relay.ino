/*
  ESP32 DS18B20 Temperature + Relay + MQTT
  =====================================================
  - เซ็นเซอร์ DS18B20 ต่อที่ขา GPIO14 (D14)
  - Relay ต่อที่ขา GPIO17 (TX2)
  - เชื่อมต่อ WiFi ผ่าน WiFiManager (ตั้งค่าง่าย ไม่ต้องแก้โค้ด)
  - ส่งค่าอุณหภูมิผ่าน MQTT ไปที่ topic: home/timer/esp32_1/temp
  - เข้าโหมด Auto เสมอ: อุณหภูมิ >= 50°C -> Relay OFF, ต่ำกว่า 50°C -> Relay ON
*/

#include <DallasTemperature.h>
#include <OneWire.h>
#include <PubSubClient.h>
#include <WiFi.h>
#include <WiFiManager.h>

// ========== Hardware Pins ==========
#define DS18B20_PIN 14 // DS18B20 ต่อที่ขา GPIO14 (D14)
#define RELAY_PIN 17   // Relay ต่อที่ขา GPIO17 (TX2)
#define LED_PIN 2      // LED Builtin บน ESP32 (GPIO2)

// ========== MQTT Configuration ==========
const char *mqtt_server = "10.13.40.99";
const int mqtt_port = 1883;
const char *mqtt_topic_temp = "home/timer/esp32_1/temp";

WiFiClient espClient;
PubSubClient mqttClient(espClient);

// ========== Objects ==========
OneWire oneWire(DS18B20_PIN);
DallasTemperature sensors(&oneWire);

// ========== Variables ==========
float temperature = 0;
float setpoint = 50.0;   // อุณหภูมิตัดการทำงานที่ 50 องศา
bool relayState = false; // false = OFF, true = ON
bool sensorConnected = false;
int failCount = 0;
const int MAX_FAIL = 5;

unsigned long lastRead = 0;
const unsigned long READ_INTERVAL = 1000; // อ่านค่า/ส่งคุกครั้ง ทุก 1 วินาที

unsigned long lastBlink = 0;
const unsigned long BLINK_INTERVAL = 500;
bool ledState = false;

// ========== Relay Control ==========
void setRelay(bool state) {
  if (relayState != state) {
    relayState = state;
    // กรณี Relay เป็นทำงานแบบ Active High (HIGH=ON, LOW=OFF)
    // หาก Relay ของคุณเป็น Active Low ให้สลับเป็น !relayState
    digitalWrite(RELAY_PIN, relayState ? HIGH : LOW);
    Serial.printf("[RELAY] %s\n", relayState ? "ON" : "OFF");
  }
}

// ========== Auto Mode Logic ==========
void autoControl() {
  if (!sensorConnected) {
    // กรณีเซ็นเซอร์หลุดหรือพัง ควรบังคับปิด Relay เพื่อความปลอดภัย
    setRelay(false);
    return;
  }

  // อุณหภูมิ >= 50 -> ปิด Relay (OFF ตัดความร้อน)
  // อุณหภูมิ < 50 -> เปิด Relay (ON ทำความร้อนต่อ)
  if (temperature >= setpoint) {
    if (relayState) {
      setRelay(false);
      Serial.printf(
          "[AUTO] Temp %.1f >= Setpoint %.1f -> Relay OFF (Cut Heat)\n",
          temperature, setpoint);
    }
  } else {
    if (!relayState) {
      setRelay(true);
      Serial.printf("[AUTO] Temp %.1f < Setpoint %.1f -> Relay ON (Heating)\n",
                    temperature, setpoint);
    }
  }
}

// ========== MQTT Functions ==========
void mqttReconnect() {
  if (mqttClient.connected())
    return;

  static unsigned long lastMqttTry = 0;
  if (millis() - lastMqttTry < 5000)
    return;
  lastMqttTry = millis();

  Serial.println("[MQTT] Connecting to broker...");

  // สร้าง Client ID แบบสุ่ม ป้องกันการเตะกันเองหากมีหลายตัว
  String clientId = "esp32_tempNode_";
  clientId += String(random(0xffff), HEX);

  if (mqttClient.connect(clientId.c_str())) {
    Serial.println("[MQTT] Connected!");
  } else {
    Serial.print("[MQTT] Failed, rc=");
    Serial.println(mqttClient.state());
  }
}

// ========== Setup ==========
void setup() {
  Serial.begin(115200);
  Serial.println("\n==============================================");
  Serial.println("  ESP32 DS18B20 + MQTT Auto Relay (50 C)");
  Serial.println("==============================================");

  pinMode(LED_PIN, OUTPUT);
  digitalWrite(LED_PIN, LOW);

  pinMode(RELAY_PIN, OUTPUT);
  digitalWrite(RELAY_PIN, LOW); // ปลอดภัยไว้ก่อน บังคับ Relay OFF ก่อนทำงาน

  // เริ่มต้นเซ็นเซอร์ DS18B20
  sensors.begin();
  int deviceCount = sensors.getDeviceCount();
  Serial.printf("[OK] DS18B20 initialized on GPIO14, found %d device(s)\n",
                deviceCount);
  sensorConnected = (deviceCount > 0);

  // ตั้งค่า WiFi ผ่าน WiFiManager (มีหน้าเว็บตั้งค่า WiFi 192.168.4.1 สมัยเปิดเครื่องครั้งแรก)
  WiFiManager wm;
  Serial.println("[WIFI] Connecting to WiFi or starting AP...");

  // wm.resetSettings(); // เปิดให้ทำงานบรรทัดนี้หากต้องการล้างค่า WiFi เก่าทิ้ง

  if (!wm.autoConnect("ESP32-TEMP-SENSOR")) {
    Serial.println("[WIFI] Failed to connect and hit timeout");
    delay(3000);
    ESP.restart(); // รีสตาร์ทตัวเองหากต่อ WiFi ไม่ผ่าน
  }

  Serial.print("[WIFI] Connected! IP: ");
  Serial.println(WiFi.localIP());

  // พร้อมใช้งาน MQTT
  mqttClient.setServer(mqtt_server, mqtt_port);
}

// ========== Loop ==========
void loop() {
  // รักษาสถานะ MQTT
  if (WiFi.status() == WL_CONNECTED) {
    mqttReconnect();
    mqttClient.loop();
  }

  // LED แสดงสถานะ (สว่างค้าง = เซ็นเซอร์ปกติ, กระพริบ = เซ็นเซอร์พัง)
  if (sensorConnected) {
    digitalWrite(LED_PIN, HIGH);
  } else {
    if (millis() - lastBlink >= BLINK_INTERVAL) {
      lastBlink = millis();
      ledState = !ledState;
      digitalWrite(LED_PIN, ledState ? HIGH : LOW);
    }
  }

  // อ่านอุณหภูมิและทำการควบคุม
  if (millis() - lastRead >= READ_INTERVAL) {
    lastRead = millis();

    sensors.requestTemperatures();
    float t = sensors.getTempCByIndex(0);

    if (t == DEVICE_DISCONNECTED_C || t == -127.0) {
      failCount++;
      if (failCount >= MAX_FAIL) {
        sensorConnected = false;
        Serial.println("[ERR] Sensor Disconnected!");
        autoControl(); // จะพุ่งไปปิด Relay ตัดความร้อนทิ้งเพื่อความปลอดภัย
      }
    } else {
      failCount = 0;
      sensorConnected = true;
      temperature = t;

      // 1. ระบบ Auto ควบคุม Relay ตัด 50 องศา
      autoControl();

      // 2. ปริ้นท์ค่าบอกทาง Serial Monitor
      Serial.printf("Temp: %.1f °C | Relay: %s\n", temperature,
                    relayState ? "ON (Heat)" : "OFF (Cut)");

      // 3. ส่งอุณหภูมิผ่าน MQTT ไปให้ Status Page แสดง
      if (mqttClient.connected()) {
        char tempStr[10];
        snprintf(tempStr, sizeof(tempStr), "%.1f", temperature);
        mqttClient.publish(mqtt_topic_temp, tempStr);
      }
    }
  }
}
