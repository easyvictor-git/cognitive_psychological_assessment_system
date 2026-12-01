/// 阻抗检测进行中时抑制 DeviceManager watchdog 重连。
///
/// LeadOff SDK 流程会临时 stopCollect；若 watchdog 把「已连未采」当成掉线并
/// forceDisconnect + 重连，会把检测打断，表现为半路断联、卡住直到超时。
class LeadOffSession {
  LeadOffSession._();

  static int _depth = 0;

  static bool get isActive => _depth > 0;

  static void begin() => _depth++;

  static void end() {
    if (_depth > 0) _depth--;
  }
}
