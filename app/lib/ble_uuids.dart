/// Bluetooth names and UUIDs shared with the ESP32 firmware.
/// The firmware must advertise these names and expose these characteristics.
class ZUuids {
  static const podName = 'ZEPHYRA-POD';
  static const pendantName = 'ZEPHYRA-PND';

  // Standard Bluetooth SIG services (16-bit)
  static const envService = '181a'; // Environmental Sensing
  static const temperature = '2a6e'; // sint16, 0.01 degC, little-endian
  static const humidity = '2a6f'; // uint16, 0.01 %, little-endian
  static const batteryService = '180f';
  static const batteryLevel = '2a19'; // uint8, 0-100 %

  // ZEPHYRA custom services (128-bit)
  static const dustService = 'b7e10000-8d3c-4c2a-9a51-5a3e2f6d1000';
  static const dustChar = 'b7e10001-8d3c-4c2a-9a51-5a3e2f6d1000'; // uint16 dust_mv, uint16 dust_index
  /// Pod config. Write: 0x01 = save clean-air baseline, 0x02 lo hi = reading interval (s),
  /// 0x03 = take a reading now. Read: uint16 interval in seconds.
  static const podConfig = 'b7e10002-8d3c-4c2a-9a51-5a3e2f6d1000';
  static const ionService = 'b7e10010-8d3c-4c2a-9a51-5a3e2f6d1000';
  static const ionState = 'b7e10011-8d3c-4c2a-9a51-5a3e2f6d1000'; // uint8 state (0 off,1 on,2 locked), uint8 minutes left, [uint8 1 = restarted after power dip]
  static const ionCommand = 'b7e10012-8d3c-4c2a-9a51-5a3e2f6d1000'; // write: uint8 on/off, uint8 minutes

  static const _base = '-0000-1000-8000-00805f9b34fb';

  /// True if [uuid] (as reported by the phone) is the same UUID as [want].
  /// Handles both 16-bit short form ("2a6e") and full 128-bit form.
  static bool matches(String uuid, String want) {
    final s = uuid.toLowerCase();
    final w = want.toLowerCase();
    if (s == w) return true;
    if (w.length == 4 && s == '0000$w$_base') return true;
    if (s.length == 4 && w == '0000$s$_base') return true;
    return false;
  }
}
