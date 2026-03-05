#include <NeoPixelBus.h>
#include <Preferences.h>
#include <PubSubClient.h>
#include <WiFi.h>
#include <WiFiManager.h>


// ================== LED MATRIX CONFIG ==================
const uint16_t PixelWidth = 32;
const uint16_t PixelHeight = 8;
const uint16_t PixelCount = PixelWidth * PixelHeight;
#define LED_PIN 13
#define BOOT_PIN 0

NeoPixelBus<NeoGrbFeature, Neo800KbpsMethod> strip(PixelCount, LED_PIN);

// ================== COLORS ==================
const RgbColor COLOR_RED(15, 0, 0);
const RgbColor COLOR_GREEN(0, 15, 0);
const RgbColor COLOR_YELLOW(15, 12, 0);
const RgbColor COLOR_BLUE(0, 0, 15);
const RgbColor COLOR_OFF(0, 0, 0);

// ================== GLOBALS ==================
Preferences preferences;
char mqtt_server[40] = "192.168.1.100";
char mqtt_port_str[6] = "1883";
const char *esp_id = "esp32_1";

WiFiClient espClient;
PubSubClient client(espClient);

// ================== TIMER STATE ==================
struct TimerState {
  uint16_t seconds;
  uint8_t phase; // 0=Stop, 1=Green, 2=Yellow
  uint8_t mode;
  bool active;
  bool paused; // [NEW] จัดการ Pause/Resume
};

TimerState timerLeft = {0, 0, 0, false, false};
TimerState timerRight = {0, 0, 0, false, false};

uint32_t lastTickMs = 0;
uint32_t lastSyncMs = 0; // [NEW] สำหรับส่ง Sync ทุกๆ N วินาที
bool dirty = true;

// ตัวแปรสำหรับ Effect แสดงสถานะ
unsigned long lastRxTime = 0; // เวลาล่าสุดที่ได้รับข้อมูล

// ================== DISPLAY HELPERS ==================
inline uint16_t indexFromXY(uint16_t x, uint16_t y) {
  if (x % 2 == 0)
    return x * PixelHeight + y;
  return x * PixelHeight + (PixelHeight - 1 - y);
}

const uint8_t font3x5[10][5] = {
    {0b111, 0b101, 0b101, 0b101, 0b111}, {0b010, 0b110, 0b010, 0b010, 0b111},
    {0b111, 0b001, 0b111, 0b100, 0b111}, {0b111, 0b001, 0b111, 0b001, 0b111},
    {0b101, 0b101, 0b111, 0b001, 0b001}, {0b111, 0b100, 0b111, 0b001, 0b111},
    {0b111, 0b100, 0b111, 0b101, 0b111}, {0b111, 0b001, 0b010, 0b100, 0b100},
    {0b111, 0b101, 0b111, 0b101, 0b111}, {0b111, 0b101, 0b111, 0b001, 0b111}};

void drawDigit3x5(uint16_t x, uint16_t y, uint8_t digit,
                  const RgbColor &color) {
  if (digit > 9)
    return;
  for (uint8_t row = 0; row < 5; row++) {
    uint8_t bits = font3x5[digit][row];
    for (uint8_t col = 0; col < 3; col++) {
      if (bits & (1 << (2 - col))) {
        uint16_t xx = x + col;
        uint16_t yy = y + row;
        if (xx < PixelWidth && yy < PixelHeight) {
          strip.SetPixelColor(indexFromXY(xx, yy), color);
        }
      }
    }
  }
}

void drawVLine(uint16_t x, const RgbColor &color) {
  if (x >= PixelWidth)
    return;
  for (uint16_t y = 0; y < PixelHeight; y++) {
    strip.SetPixelColor(indexFromXY(x, y), color);
  }
}

void drawNumberInArea(uint16_t areaX, uint16_t areaW, uint16_t value,
                      const RgbColor &color) {
  const uint8_t glyphW = 3, glyphH = 5, spacing = 1;
  const uint8_t yStart = (PixelHeight - glyphH) / 2;
  uint8_t digits[3];
  uint8_t count = 0;

  if (value >= 100) {
    digits[0] = (value / 100) % 10;
    digits[1] = (value / 10) % 10;
    digits[2] = value % 10;
    count = 3;
  } else if (value >= 10) {
    digits[0] = (value / 10) % 10;
    digits[1] = value % 10;
    count = 2;
  } else {
    digits[0] = value % 10;
    count = 1;
  }

  uint8_t totalW = count * glyphW + (count - 1) * spacing;
  int16_t xStart = areaX + (int16_t)(areaW - totalW) / 2;
  if (xStart < (int16_t)areaX)
    xStart = areaX;

  for (uint8_t i = 0; i < count; i++) {
    uint16_t x = xStart + i * (glyphW + spacing);
    drawDigit3x5(x, yStart, digits[i], color);
  }
}

// Minimal Font 5x7
bool getGlyph5x7(char c, uint8_t out[7]) {
  switch (c) {
  case ' ': {
    uint8_t g[7] = {0, 0, 0, 0, 0, 0, 0};
    memcpy(out, g, 7);
    return true;
  }
  case '!': {
    uint8_t g[7] = {0x04, 0x04, 0x04, 0x04, 0x04, 0x00, 0x04};
    memcpy(out, g, 7);
    return true;
  }
  case 'M': {
    uint8_t g[7] = {0x11, 0x1B, 0x15, 0x15, 0x11, 0x11, 0x11};
    memcpy(out, g, 7);
    return true;
  }
  case 'Q': {
    uint8_t g[7] = {0x0E, 0x11, 0x11, 0x11, 0x15, 0x09, 0x16};
    memcpy(out, g, 7);
    return true;
  }
  case 'T': {
    uint8_t g[7] = {0x1F, 0x04, 0x04, 0x04, 0x04, 0x04, 0x04};
    memcpy(out, g, 7);
    return true;
  }
  case '.': {
    uint8_t g[7] = {0, 0, 0, 0, 0, 0, 0x04};
    memcpy(out, g, 7);
    return true;
  }
  case 'O': {
    uint8_t g[7] = {0x0E, 0x11, 0x11, 0x11, 0x11, 0x11, 0x0E};
    memcpy(out, g, 7);
    return true;
  }
  case 'K': {
    uint8_t g[7] = {0x11, 0x12, 0x14, 0x18, 0x14, 0x12, 0x11};
    memcpy(out, g, 7);
    return true;
  }
  case 'W': {
    uint8_t g[7] = {0x11, 0x11, 0x11, 0x15, 0x15, 0x15, 0x0A};
    memcpy(out, g, 7);
    return true;
  }
  case 'I': {
    uint8_t g[7] = {0x1F, 0x04, 0x04, 0x04, 0x04, 0x04, 0x1F};
    memcpy(out, g, 7);
    return true;
  }
  case 'F': {
    uint8_t g[7] = {0x1F, 0x10, 0x10, 0x1E, 0x10, 0x10, 0x10};
    memcpy(out, g, 7);
    return true;
  }
  case 'R': {
    uint8_t g[7] = {0x1F, 0x11, 0x11, 0x1E, 0x14, 0x12, 0x11};
    memcpy(out, g, 7);
    return true;
  }
  case 'E': {
    uint8_t g[7] = {0x1F, 0x11, 0x11, 0x1E, 0x10, 0x11, 0x1F};
    memcpy(out, g, 7);
    return true;
  }
  case 'S': {
    uint8_t g[7] = {0x0E, 0x11, 0x10, 0x0E, 0x01, 0x11, 0x0E};
    memcpy(out, g, 7);
    return true;
  }
  default:
    return false;
  }
}

void drawChar5x7(int16_t x, int16_t y, char c, const RgbColor &color) {
  uint8_t g[7];
  if (!getGlyph5x7(c, g))
    return;
  for (int row = 0; row < 7; row++) {
    uint8_t bits = g[row];
    for (int col = 0; col < 5; col++) {
      if (bits & (1 << (4 - col))) {
        int16_t xx = x + col;
        int16_t yy = y + row;
        if (xx >= 0 && xx < (int16_t)PixelWidth && yy >= 0 &&
            yy < (int16_t)PixelHeight) {
          strip.SetPixelColor(indexFromXY((uint16_t)xx, (uint16_t)yy), color);
        }
      }
    }
  }
}

void showTextCentered(const char *s, const RgbColor &color) {
  strip.ClearTo(COLOR_OFF);
  int16_t w = 0;
  for (const char *p = s; *p; p++)
    w += 6;
  w--;
  int16_t x = (PixelWidth - w) / 2;
  int16_t y = (PixelHeight - 7) / 2;

  int16_t cx = x;
  for (; *s; s++) {
    drawChar5x7(cx, y, *s, color);
    cx += 6;
  }
  strip.Show();
}

// ================== LOGIC: START TIMER ==================
void startTimerLogic(TimerState &t, int mode) {
  t.mode = mode;
  t.phase = 1;
  t.active = true;
  t.paused = true; // [UPDATE] กดเริ่มปุ๊บ ให้ค้างสถานะ Pause ไว้ก่อนจนกว่าจะสั่ง N

  if (mode == 1)
    t.seconds = 300;
  else if (mode == 2)
    t.seconds = 600;
  else if (mode == 3)
    t.seconds = 900;
  else
    t.seconds = 0;

  dirty = true;
}

void updateTimerLogic(TimerState &t) {
  if (!t.active || t.paused)
    return; // [NEW] ไม่นับเวลาถ้า pause

  if (t.seconds > 0)
    t.seconds--;

  if (t.seconds == 0) {
    if (t.phase == 1) {
      t.phase = 2;
      if (t.mode == 1)
        t.seconds = 180;
      else if (t.mode == 2)
        t.seconds = 300;
      else if (t.mode == 3)
        t.seconds = 300;
    } else if (t.phase == 2) {
      t.phase = 0;
      t.seconds = 0;
      t.active = false;
    }
  }
}

// ================== MQTT SYNC ==================
void publishSyncData() {
  if (!client.connected())
    return;
  // ส่งข้อมูลทุกๆ 15 วินาที หรือเมื่อเริ่ม/หยุด เพื่อเป็น Sync Truth เช็คของแอป
  // format: SYNC,T1,phase,sec,T2,phase,sec
  char payload[50];
  snprintf(payload, sizeof(payload), "SYNC,1,%d,%d,2,%d,%d",
           timerLeft.active ? (timerLeft.paused ? 3 : timerLeft.phase) : 0,
           timerLeft.seconds,
           timerRight.active ? (timerRight.paused ? 3 : timerRight.phase) : 0,
           timerRight.seconds);

  String topic = String("home/timer/") + esp_id + "/sync";
  client.publish(topic.c_str(), payload);
}

// ================== MQTT CALLBACK ==================
void callback(char *topic, byte *payload, unsigned int length) {
  // 1. แจ้งสถานะว่า "ได้รับข้อมูลแล้ว" (Trigger RX Indicator)
  lastRxTime = millis();
  dirty = true; // บังคับวาดหน้าจอใหม่ทันทีเพื่อโชว์จุดสีฟ้า

  char msg[20];
  if (length >= 20)
    length = 19;
  memcpy(msg, payload, length);
  msg[length] = '\0';

  Serial.print("MQTT RX: ");
  Serial.println(msg);

  // Parse Command:
  // "1,2" -> เริ่มตู้ 1 โปรแกรม 2
  // "1,P" -> หยุดชั่วคราวตู้ 1
  // "1,N" -> นับต่อตู้ 1
  char *separator = strchr(msg, ',');
  if (separator != NULL) {
    *separator = 0;
    int cabinet = atoi(msg);
    char *cmd = separator + 1;

    TimerState *targetTimer =
        (cabinet == 1) ? &timerLeft : ((cabinet == 2) ? &timerRight : NULL);

    if (targetTimer != NULL) {
      if (strcmp(cmd, "P") == 0) {
        targetTimer->paused = true;
      } else if (strcmp(cmd, "N") == 0) {
        targetTimer->paused = false;
      } else {
        int modeValue = atoi(cmd);
        if (modeValue > 0) {
          startTimerLogic(*targetTimer, modeValue);
        }
      }
      publishSyncData(); // Publish ทันทีเมื่อเปลี่ยนสถานะ
    }
  }
}

// ================== CONFIG & CONNECTION ==================
void checkResetButton() {
  pinMode(BOOT_PIN, INPUT_PULLUP);
  if (digitalRead(BOOT_PIN) == LOW) {
    showTextCentered("...", COLOR_RED);
    strip.Show();
    delay(1000);
    showTextCentered("RST?", COLOR_RED);
    strip.Show();
    delay(2000);

    if (digitalRead(BOOT_PIN) == LOW) {
      showTextCentered("RESET!", COLOR_RED);
      strip.Show();
      WiFiManager wm;
      wm.resetSettings();
      preferences.begin("my-app", false);
      preferences.clear();
      preferences.end();
      delay(2000);
      ESP.restart();
    }
  }
}

void setupWiFi() {
  showTextCentered("WIFI..", COLOR_BLUE);

  preferences.begin("my-app", false);
  String saved_ip = preferences.getString("mqtt_ip", "192.168.1.100");
  saved_ip.toCharArray(mqtt_server, 40);

  WiFiManager wm;
  WiFiManagerParameter p_mqtt_server("server", "MQTT IP", mqtt_server, 40);
  wm.addParameter(&p_mqtt_server);

  if (!wm.autoConnect("ESP32-TIMER-SETUP")) {
    ESP.restart();
  }

  String new_ip = p_mqtt_server.getValue();
  if (new_ip != saved_ip) {
    preferences.putString("mqtt_ip", new_ip);
    new_ip.toCharArray(mqtt_server, 40);
  }
  preferences.end();
}

void mqttReconnect() {
  if (client.connected())
    return;

  // ถ้ายังไม่ต่อ ให้โชว์สถานะ
  static unsigned long lastTry = 0;
  if (millis() - lastTry < 5000)
    return;
  lastTry = millis();

  // แสดงผลบนหน้าจอว่ากำลังต่อ
  if (timerLeft.seconds == 0 && timerRight.seconds == 0) {
    showTextCentered("MQTT..", COLOR_YELLOW);
  }

  client.setServer(mqtt_server, 1883);
  client.setCallback(callback);

  if (client.connect(esp_id)) {
    Serial.println("MQTT Connected");
    showTextCentered(" OK ", COLOR_GREEN); // โชว์ OK เมื่อต่อติด
    delay(1000);

    String topic = String("home/timer/") + esp_id + "/set";
    client.subscribe(topic.c_str());
    dirty = true; // กลับไปหน้าจอปกติ
  } else {
    Serial.print("Failed rc=");
    Serial.println(client.state());
    if (timerLeft.seconds == 0 && timerRight.seconds == 0) {
      showTextCentered("ERR", COLOR_RED); // โชว์ ERR ถ้าต่อไม่ได้
    }
    dirty = true;
  }
}

// ================== MAIN SETUP ==================
void setup() {
  Serial.begin(115200);
  strip.Begin();
  strip.Show();

  checkResetButton();
  setupWiFi();

  timerLeft.seconds = 0;
  timerLeft.phase = 0;
  timerRight.seconds = 0;
  timerRight.phase = 0;

  // บังคับต่อ MQTT ครั้งแรกแบบ Blocking เพื่อให้เห็นสถานะชัดเจน
  showTextCentered("MQTT..", COLOR_YELLOW);
  mqttReconnect();
}

// ================== MAIN LOOP ==================
void loop() {
  if (WiFi.status() == WL_CONNECTED) {
    mqttReconnect();
    client.loop();
  }

  // --- Logic นับเวลา ---
  unsigned long now = millis();
  if (now - lastTickMs >= 1000) {
    lastTickMs = now;
    updateTimerLogic(timerLeft);
    updateTimerLogic(timerRight);
    dirty = true;
  }

  // --- [NEW] Logic ส่ง Sync Data ทุกๆ 15 วินาที ---
  if (now - lastSyncMs >= 15000) {
    lastSyncMs = now;
    publishSyncData();
  }

  // --- Logic เช็ค Effect รับข้อมูล (RX Indicator) ---
  // ถ้าเพิ่งได้รับข้อมูลมาไม่เกิน 200ms ให้บังคับวาดใหม่เพื่อโชว์จุด
  if (millis() - lastRxTime < 200) {
    dirty = true;
  }

  // --- RENDER ---
  if (dirty) {
    dirty = false;
    strip.ClearTo(COLOR_OFF);

    // 1. วาดตัวเลขและเส้นคั่น
    drawVLine(15, RgbColor(5, 0, 0));

    RgbColor cLeft;
    if (timerLeft.paused)
      cLeft = COLOR_BLUE; // [NEW] Pause สีน้ำเงิน
    else
      cLeft = (timerLeft.phase == 1)
                  ? COLOR_GREEN
                  : (timerLeft.phase == 2 ? COLOR_YELLOW : COLOR_RED);

    RgbColor cRight;
    if (timerRight.paused)
      cRight = COLOR_BLUE; // [NEW] Pause สีน้ำเงิน
    else
      cRight = (timerRight.phase == 1)
                   ? COLOR_GREEN
                   : (timerRight.phase == 2 ? COLOR_YELLOW : COLOR_RED);

    drawNumberInArea(0, 16, timerLeft.seconds, cLeft);
    drawNumberInArea(16, 16, timerRight.seconds, cRight);

    // 2. [เพิ่มเติม] แสดงสถานะรับข้อมูล (จุดสีน้ำเงิน มุมซ้ายบน)
    if (millis() - lastRxTime < 200) {
      strip.SetPixelColor(indexFromXY(0, 0), COLOR_BLUE);
    }

    // 3. [เพิ่มเติม] แสดงสถานะหลุด (จุดสีแดง มุมขวาบน)
    if (!client.connected()) {
      strip.SetPixelColor(indexFromXY(31, 0), COLOR_RED);
    }

    strip.Show();
  }
}
