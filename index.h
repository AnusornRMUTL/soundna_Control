const char MAIN_page[] PROGMEM = R"=====(
<!DOCTYPE html>
<html lang="th">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>ESP32 DS18B20 + Relay Control</title>
  <style>
    @import url('https://fonts.googleapis.com/css2?family=Kanit:wght@300;400;600;700&display=swap');
    
    * { margin: 0; padding: 0; box-sizing: border-box; }
    
    body {
      font-family: 'Kanit', sans-serif;
      background: linear-gradient(135deg, #0f0c29, #302b63, #24243e);
      min-height: 100vh;
      display: flex;
      flex-direction: column;
      align-items: center;
      color: #fff;
      padding: 20px 10px 40px;
    }
    
    /* Animated background particles */
    .bg-particles {
      position: fixed;
      top: 0; left: 0;
      width: 100%; height: 100%;
      pointer-events: none;
      z-index: 0;
    }
    .bg-particles span {
      position: absolute;
      border-radius: 50%;
      background: rgba(255,255,255,0.04);
      animation: float 18s infinite;
    }
    .bg-particles span:nth-child(1) { width: 80px; height: 80px; top: 10%; left: 20%; animation-delay: 0s; }
    .bg-particles span:nth-child(2) { width: 120px; height: 120px; top: 60%; left: 75%; animation-delay: 3s; }
    .bg-particles span:nth-child(3) { width: 60px; height: 60px; top: 25%; left: 85%; animation-delay: 6s; }
    .bg-particles span:nth-child(4) { width: 100px; height: 100px; top: 80%; left: 10%; animation-delay: 9s; }
    .bg-particles span:nth-child(5) { width: 45px; height: 45px; top: 45%; left: 50%; animation-delay: 12s; }
    
    @keyframes float {
      0%, 100% { transform: translateY(0) rotate(0deg); opacity: 0.3; }
      50% { transform: translateY(-60px) rotate(180deg); opacity: 0.6; }
    }
    
    .container {
      position: relative;
      z-index: 1;
      text-align: center;
      width: 100%;
      max-width: 800px;
    }
    
    h1 {
      font-size: 1.8em;
      font-weight: 700;
      margin-bottom: 6px;
      background: linear-gradient(90deg, #00d2ff, #3a7bd5, #a855f7);
      -webkit-background-clip: text;
      -webkit-text-fill-color: transparent;
    }
    
    .subtitle {
      font-size: 0.85em;
      color: rgba(255,255,255,0.45);
      margin-bottom: 20px;
      font-weight: 300;
    }
    
    /* Sensor Badge */
    .sensor-badge {
      display: inline-flex;
      align-items: center;
      gap: 8px;
      padding: 8px 20px;
      border-radius: 50px;
      margin-bottom: 20px;
      font-size: 0.85em;
      font-weight: 600;
      transition: all 0.5s ease;
      border: 1px solid transparent;
    }
    .sensor-badge.connected {
      background: rgba(76,175,80,0.15);
      border-color: rgba(76,175,80,0.4);
      color: #81c784;
    }
    .sensor-badge.disconnected {
      background: rgba(244,67,54,0.15);
      border-color: rgba(244,67,54,0.4);
      color: #ef9a9a;
    }
    .sensor-dot {
      width: 9px; height: 9px;
      border-radius: 50%;
      transition: background 0.5s ease;
    }
    .sensor-badge.connected .sensor-dot {
      background: #4caf50;
      box-shadow: 0 0 8px rgba(76,175,80,0.6);
      animation: pulse 2s infinite;
    }
    .sensor-badge.disconnected .sensor-dot {
      background: #f44336;
      box-shadow: 0 0 8px rgba(244,67,54,0.6);
      animation: blink 1s infinite;
    }
    
    @keyframes pulse {
      0%, 100% { opacity: 1; box-shadow: 0 0 0 0 rgba(76,175,80,0.7); }
      50% { opacity: 0.7; box-shadow: 0 0 0 8px rgba(76,175,80,0); }
    }
    @keyframes blink {
      0%, 100% { opacity: 1; }
      50% { opacity: 0.3; }
    }
    
    /* Cards Grid */
    .cards {
      display: grid;
      grid-template-columns: 1fr 1fr;
      gap: 16px;
      margin-bottom: 16px;
    }
    
    .card {
      background: rgba(255,255,255,0.07);
      backdrop-filter: blur(20px);
      -webkit-backdrop-filter: blur(20px);
      border: 1px solid rgba(255,255,255,0.1);
      border-radius: 20px;
      padding: 22px 18px;
      transition: all 0.4s cubic-bezier(0.25, 0.8, 0.25, 1);
      position: relative;
      overflow: hidden;
    }
    
    .card::before {
      content: '';
      position: absolute;
      top: 0; left: -50%;
      width: 200%; height: 100%;
      background: linear-gradient(90deg, transparent, rgba(255,255,255,0.04), transparent);
      transform: skewX(-15deg);
      transition: left 0.6s;
    }
    .card:hover::before { left: 100%; }
    .card:hover {
      transform: translateY(-4px);
      box-shadow: 0 16px 48px rgba(0,0,0,0.25);
      border-color: rgba(255,255,255,0.2);
    }
    
    /* Temperature Card */
    .card-temp {
      background: linear-gradient(145deg, rgba(255,87,34,0.12), rgba(255,152,0,0.06));
      border-color: rgba(255,87,34,0.2);
    }
    .icon { font-size: 2.5em; margin-bottom: 6px; display: block; }
    .card-label {
      font-size: 0.8em;
      color: rgba(255,255,255,0.55);
      text-transform: uppercase;
      letter-spacing: 2px;
      font-weight: 400;
      margin-bottom: 6px;
    }
    .value {
      font-size: 3em;
      font-weight: 700;
      line-height: 1;
      margin-bottom: 4px;
      transition: all 0.3s ease;
    }
    .value-temp { color: #ff9800; }
    .unit {
      font-size: 0.4em;
      font-weight: 300;
      opacity: 0.7;
      vertical-align: super;
    }
    .gauge-bar {
      width: 100%;
      height: 5px;
      background: rgba(255,255,255,0.1);
      border-radius: 3px;
      margin-top: 12px;
      overflow: hidden;
    }
    .gauge-fill {
      height: 100%;
      border-radius: 3px;
      transition: width 1s ease;
    }
    .gauge-fill-temp {
      background: linear-gradient(90deg, #ff5722, #ff9800, #ffc107);
    }
    
    /* Relay Card */
    .card-relay {
      background: linear-gradient(145deg, rgba(156,39,176,0.12), rgba(103,58,183,0.06));
      border-color: rgba(156,39,176,0.2);
    }
    
    .relay-indicator {
      width: 50px; height: 50px;
      border-radius: 50%;
      margin: 0 auto 10px;
      transition: all 0.5s ease;
      display: flex;
      align-items: center;
      justify-content: center;
      font-size: 1.5em;
    }
    .relay-indicator.off {
      background: rgba(255,255,255,0.08);
      box-shadow: none;
    }
    .relay-indicator.on {
      background: rgba(76,175,80,0.3);
      box-shadow: 0 0 25px rgba(76,175,80,0.5), 0 0 50px rgba(76,175,80,0.2);
    }
    
    .relay-status {
      font-size: 1.4em;
      font-weight: 700;
      margin-bottom: 12px;
      transition: color 0.3s ease;
    }
    .relay-status.on { color: #66bb6a; }
    .relay-status.off { color: #ef5350; }
    
    .relay-btn {
      width: 100%;
      padding: 10px;
      border: none;
      border-radius: 12px;
      font-family: 'Kanit', sans-serif;
      font-size: 0.95em;
      font-weight: 600;
      cursor: pointer;
      transition: all 0.3s ease;
      letter-spacing: 1px;
    }
    .relay-btn:active { transform: scale(0.96); }
    .relay-btn.btn-on {
      background: linear-gradient(135deg, #43a047, #66bb6a);
      color: #fff;
    }
    .relay-btn.btn-on:hover { box-shadow: 0 4px 20px rgba(76,175,80,0.4); }
    .relay-btn.btn-off {
      background: linear-gradient(135deg, #e53935, #ef5350);
      color: #fff;
    }
    .relay-btn.btn-off:hover { box-shadow: 0 4px 20px rgba(244,67,54,0.4); }
    .relay-btn:disabled {
      opacity: 0.4;
      cursor: not-allowed;
      box-shadow: none !important;
    }
    
    /* Full-width cards */
    .card-full {
      grid-column: 1 / -1;
    }
    
    /* Mode Card */
    .card-mode {
      background: linear-gradient(145deg, rgba(0,150,136,0.12), rgba(0,188,212,0.06));
      border-color: rgba(0,150,136,0.2);
    }
    
    .mode-content {
      display: flex;
      align-items: center;
      justify-content: center;
      gap: 20px;
      flex-wrap: wrap;
    }
    
    .mode-label {
      font-size: 1em;
      font-weight: 400;
      color: rgba(255,255,255,0.7);
    }
    
    /* Toggle Switch */
    .toggle-container {
      display: flex;
      align-items: center;
      gap: 12px;
    }
    .toggle-text {
      font-size: 0.9em;
      font-weight: 600;
      min-width: 60px;
      transition: color 0.3s ease;
    }
    .toggle-text.active { color: #4fc3f7; }
    .toggle-text.inactive { color: rgba(255,255,255,0.35); }
    
    .toggle {
      position: relative;
      width: 56px;
      height: 28px;
      cursor: pointer;
    }
    .toggle input {
      opacity: 0;
      width: 0;
      height: 0;
    }
    .toggle-slider {
      position: absolute;
      top: 0; left: 0; right: 0; bottom: 0;
      background: rgba(255,255,255,0.15);
      border-radius: 28px;
      transition: all 0.4s ease;
    }
    .toggle-slider::before {
      content: '';
      position: absolute;
      width: 22px; height: 22px;
      left: 3px; bottom: 3px;
      background: #fff;
      border-radius: 50%;
      transition: all 0.4s ease;
      box-shadow: 0 2px 6px rgba(0,0,0,0.3);
    }
    .toggle input:checked + .toggle-slider {
      background: linear-gradient(135deg, #00acc1, #4fc3f7);
      box-shadow: 0 0 15px rgba(0,172,193,0.4);
    }
    .toggle input:checked + .toggle-slider::before {
      transform: translateX(28px);
    }
    
    /* Setpoint Card */
    .card-setpoint {
      background: linear-gradient(145deg, rgba(255,193,7,0.12), rgba(255,152,0,0.06));
      border-color: rgba(255,193,7,0.2);
    }
    
    .setpoint-content {
      display: flex;
      align-items: center;
      justify-content: center;
      gap: 12px;
      flex-wrap: wrap;
    }
    
    .setpoint-input-group {
      display: flex;
      align-items: center;
      gap: 8px;
    }
    
    .setpoint-input {
      width: 90px;
      padding: 10px 14px;
      border: 1px solid rgba(255,193,7,0.3);
      border-radius: 12px;
      background: rgba(255,255,255,0.08);
      color: #ffc107;
      font-family: 'Kanit', sans-serif;
      font-size: 1.3em;
      font-weight: 600;
      text-align: center;
      outline: none;
      transition: all 0.3s ease;
    }
    .setpoint-input:focus {
      border-color: rgba(255,193,7,0.6);
      box-shadow: 0 0 15px rgba(255,193,7,0.15);
      background: rgba(255,255,255,0.12);
    }
    .setpoint-unit {
      font-size: 1.1em;
      color: rgba(255,255,255,0.5);
      font-weight: 400;
    }
    
    .save-btn {
      padding: 10px 28px;
      border: none;
      border-radius: 12px;
      background: linear-gradient(135deg, #f9a825, #ffc107);
      color: #1a1a2e;
      font-family: 'Kanit', sans-serif;
      font-size: 0.95em;
      font-weight: 700;
      cursor: pointer;
      transition: all 0.3s ease;
      letter-spacing: 0.5px;
    }
    .save-btn:hover {
      box-shadow: 0 4px 20px rgba(255,193,7,0.35);
      transform: translateY(-2px);
    }
    .save-btn:active { transform: scale(0.96) translateY(0); }
    .save-btn.saved {
      background: linear-gradient(135deg, #43a047, #66bb6a);
      color: #fff;
    }
    
    .setpoint-current {
      font-size: 0.8em;
      color: rgba(255,255,255,0.4);
      margin-top: 10px;
    }
    
    /* Status bar */
    .status-bar {
      margin-top: 16px;
      display: flex;
      align-items: center;
      justify-content: center;
      gap: 8px;
      color: rgba(255,255,255,0.35);
      font-size: 0.75em;
    }
    .status-dot {
      width: 7px; height: 7px;
      border-radius: 50%;
      background: #4caf50;
      animation: pulse 2s infinite;
    }
    .error .status-dot {
      background: #f44336;
      animation: none;
    }
    
    /* Animations */
    @keyframes fadeInUp {
      from { opacity: 0; transform: translateY(20px); }
      to { opacity: 1; transform: translateY(0); }
    }
    .card:nth-child(1) { animation: fadeInUp 0.5s ease 0.1s both; }
    .card:nth-child(2) { animation: fadeInUp 0.5s ease 0.2s both; }
    .card:nth-child(3) { animation: fadeInUp 0.5s ease 0.3s both; }
    .card:nth-child(4) { animation: fadeInUp 0.5s ease 0.4s both; }
    
    /* Toast notification */
    .toast {
      position: fixed;
      bottom: 30px;
      left: 50%;
      transform: translateX(-50%) translateY(100px);
      padding: 12px 28px;
      border-radius: 14px;
      font-family: 'Kanit', sans-serif;
      font-size: 0.9em;
      font-weight: 600;
      z-index: 100;
      opacity: 0;
      transition: all 0.4s cubic-bezier(0.68, -0.55, 0.27, 1.55);
      backdrop-filter: blur(12px);
      border: 1px solid rgba(255,255,255,0.1);
    }
    .toast.show {
      opacity: 1;
      transform: translateX(-50%) translateY(0);
    }
    .toast.success {
      background: rgba(76,175,80,0.25);
      color: #81c784;
      border-color: rgba(76,175,80,0.3);
    }
    .toast.error {
      background: rgba(244,67,54,0.25);
      color: #ef9a9a;
      border-color: rgba(244,67,54,0.3);
    }
    .toast.info {
      background: rgba(33,150,243,0.25);
      color: #90caf9;
      border-color: rgba(33,150,243,0.3);
    }
    
    @media (max-width: 520px) {
      .cards {
        grid-template-columns: 1fr;
      }
      h1 { font-size: 1.4em; }
      .value { font-size: 2.5em; }
      .mode-content { flex-direction: column; gap: 12px; }
      .setpoint-content { flex-direction: column; }
    }
  </style>
</head>
<body>
  <div class="bg-particles">
    <span></span><span></span><span></span><span></span><span></span>
  </div>
  
  <div class="container">
    <h1>&#x1F321;&#xFE0F; ESP32 DS18B20 + Relay</h1>
    <p class="subtitle">Temperature Monitor &amp; Relay Control &bull; AP Mode</p>
    
    <div class="sensor-badge disconnected" id="sensorBadge">
      <div class="sensor-dot"></div>
      <span id="sensorStatus">DS18B20 Checking...</span>
    </div>
    
    <div class="cards">
      
      <!-- Temperature Card -->
      <div class="card card-temp">
        <span class="icon">&#x1F525;</span>
        <div class="card-label">Temperature</div>
        <div class="value value-temp" id="temp">--<span class="unit"> &deg;C</span></div>
        <div class="gauge-bar"><div class="gauge-fill gauge-fill-temp" id="tempBar" style="width: 0%"></div></div>
      </div>
      
      <!-- Relay Card -->
      <div class="card card-relay">
        <span class="icon">&#x26A1;</span>
        <div class="card-label">Relay Control</div>
        <div class="relay-indicator off" id="relayIndicator">&#x1F50C;</div>
        <div class="relay-status off" id="relayStatus">OFF</div>
        <button class="relay-btn btn-on" id="relayBtn" onclick="toggleRelay()">TURN ON</button>
      </div>
      
      <!-- Mode Card -->
      <div class="card card-mode card-full">
        <div class="card-label" style="margin-bottom: 14px;">&#x2699;&#xFE0F; Operating Mode</div>
        <div class="mode-content">
          <div class="toggle-container">
            <span class="toggle-text active" id="manualLabel">MANUAL</span>
            <label class="toggle">
              <input type="checkbox" id="modeToggle" onchange="toggleMode()">
              <span class="toggle-slider"></span>
            </label>
            <span class="toggle-text inactive" id="autoLabel">AUTO</span>
          </div>
          <div class="mode-label" id="modeDesc">&#x1F449; ควบคุม Relay ด้วยตัวเอง</div>
        </div>
      </div>
      
      <!-- Setpoint Card -->
      <div class="card card-setpoint card-full">
        <div class="card-label" style="margin-bottom: 14px;">&#x1F3AF; Auto Setpoint Temperature</div>
        <div class="setpoint-content">
          <div class="setpoint-input-group">
            <input type="number" class="setpoint-input" id="setpointInput" value="30.0" min="-20" max="125" step="0.5">
            <span class="setpoint-unit">&deg;C</span>
          </div>
          <button class="save-btn" id="saveBtn" onclick="saveSetpoint()">&#x1F4BE; SAVE TO EEPROM</button>
        </div>
        <div class="setpoint-current" id="setpointInfo">Current setpoint: <strong id="currentSetpoint">30.0</strong>&deg;C</div>
      </div>
      
    </div>
    
    <div class="status-bar" id="statusBar">
      <div class="status-dot"></div>
      <span id="statusText">Connecting...</span>
    </div>
  </div>
  
  <!-- Toast -->
  <div class="toast" id="toast"></div>
  
  <script>
    var currentRelay = false;
    var currentAuto = false;
    
    function showToast(msg, type) {
      var t = document.getElementById('toast');
      t.textContent = msg;
      t.className = 'toast ' + type + ' show';
      setTimeout(function() { t.classList.remove('show'); }, 2500);
    }
    
    function updateSensorBadge(connected) {
      var badge = document.getElementById('sensorBadge');
      var label = document.getElementById('sensorStatus');
      badge.classList.remove('connected', 'disconnected');
      if (connected) {
        badge.classList.add('connected');
        label.textContent = 'DS18B20 Connected';
      } else {
        badge.classList.add('disconnected');
        label.textContent = 'DS18B20 Disconnected';
      }
    }
    
    function updateRelayUI(isOn) {
      var indicator = document.getElementById('relayIndicator');
      var status = document.getElementById('relayStatus');
      var btn = document.getElementById('relayBtn');
      
      indicator.classList.remove('on', 'off');
      status.classList.remove('on', 'off');
      
      if (isOn) {
        indicator.classList.add('on');
        status.classList.add('on');
        status.textContent = 'ON';
        btn.textContent = 'TURN OFF';
        btn.className = 'relay-btn btn-off';
      } else {
        indicator.classList.add('off');
        status.classList.add('off');
        status.textContent = 'OFF';
        btn.textContent = 'TURN ON';
        btn.className = 'relay-btn btn-on';
      }
      
      btn.disabled = currentAuto;
    }
    
    function updateModeUI(isAuto) {
      var toggle = document.getElementById('modeToggle');
      var manualLabel = document.getElementById('manualLabel');
      var autoLabel = document.getElementById('autoLabel');
      var desc = document.getElementById('modeDesc');
      var btn = document.getElementById('relayBtn');
      
      toggle.checked = isAuto;
      
      if (isAuto) {
        manualLabel.className = 'toggle-text inactive';
        autoLabel.className = 'toggle-text active';
        desc.innerHTML = '&#x1F916; Relay ควบคุมอัตโนมัติตามอุณหภูมิ';
        btn.disabled = true;
      } else {
        manualLabel.className = 'toggle-text active';
        autoLabel.className = 'toggle-text inactive';
        desc.innerHTML = '&#x1F449; ควบคุม Relay ด้วยตัวเอง';
        btn.disabled = false;
      }
    }
    
    function fetchData() {
      fetch('/data')
        .then(function(r) { return r.json(); })
        .then(function(d) {
          var sb = document.getElementById('statusBar');
          sb.classList.remove('error');
          
          updateSensorBadge(d.connected);
          
          currentRelay = d.relay;
          currentAuto = d.autoMode;
          
          if (d.connected) {
            var t = d.temperature.toFixed(1);
            document.getElementById('temp').innerHTML = t + '<span class="unit"> &deg;C</span>';
            var tp = Math.min(Math.max(d.temperature / 60 * 100, 0), 100);
            document.getElementById('tempBar').style.width = tp + '%';
          } else {
            document.getElementById('temp').innerHTML = '--<span class="unit"> &deg;C</span>';
            document.getElementById('tempBar').style.width = '0%';
          }
          
          updateRelayUI(d.relay);
          updateModeUI(d.autoMode);
          
          document.getElementById('currentSetpoint').textContent = d.setpoint.toFixed(1);
          document.getElementById('setpointInput').value = d.setpoint.toFixed(1);
          
          document.getElementById('statusText').textContent = 'Updated: ' + new Date().toLocaleTimeString();
        })
        .catch(function() {
          document.getElementById('statusText').textContent = 'Connection Lost';
          document.getElementById('statusBar').classList.add('error');
          updateSensorBadge(false);
        });
    }
    
    function toggleRelay() {
      if (currentAuto) return;
      var newState = currentRelay ? 'off' : 'on';
      fetch('/relay?state=' + newState)
        .then(function(r) { return r.json(); })
        .then(function(d) {
          currentRelay = d.relay;
          updateRelayUI(d.relay);
          showToast('Relay ' + (d.relay ? 'ON' : 'OFF'), d.relay ? 'success' : 'info');
        })
        .catch(function() { showToast('Error!', 'error'); });
    }
    
    function toggleMode() {
      var newMode = currentAuto ? 'manual' : 'auto';
      fetch('/mode?mode=' + newMode)
        .then(function(r) { return r.json(); })
        .then(function(d) {
          currentAuto = d.autoMode;
          updateModeUI(d.autoMode);
          showToast('Mode: ' + (d.autoMode ? 'AUTO' : 'MANUAL'), 'info');
          fetchData();
        })
        .catch(function() { showToast('Error!', 'error'); });
    }
    
    function saveSetpoint() {
      var val = parseFloat(document.getElementById('setpointInput').value);
      if (isNaN(val) || val < -20 || val > 125) {
        showToast('Invalid value! (-20 to 125)', 'error');
        return;
      }
      var btn = document.getElementById('saveBtn');
      btn.disabled = true;
      
      fetch('/setpoint?value=' + val.toFixed(1))
        .then(function(r) { return r.json(); })
        .then(function(d) {
          document.getElementById('currentSetpoint').textContent = d.setpoint.toFixed(1);
          btn.className = 'save-btn saved';
          btn.innerHTML = '&#x2705; SAVED!';
          showToast('Saved ' + d.setpoint.toFixed(1) + '°C to EEPROM', 'success');
          setTimeout(function() {
            btn.className = 'save-btn';
            btn.innerHTML = '&#x1F4BE; SAVE TO EEPROM';
            btn.disabled = false;
          }, 2000);
        })
        .catch(function() {
          showToast('Save failed!', 'error');
          btn.disabled = false;
        });
    }
    
    fetchData();
    setInterval(fetchData, 2000);
  </script>
</body>
</html>
)=====";
