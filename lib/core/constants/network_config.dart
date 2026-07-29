class NetworkConfig {
  static const int apiPort = 8000;
  static const int socketPort = 8080;
  static const String socketAppKey = 'onelitokoiauctionkey';
  static const String healthCheckPath = '/up';
  static const String priorityIp = '192.168.100.211'; // DevBadar Server IP
  static const String prefKeySavedIp = 'saved_server_ip';
  static const String deviceName = 'Tablet Operator 1'; // Device identifier for audit logs
  static const Duration connectTimeout = Duration(seconds: 4);
  static const Duration scanHostTimeout = Duration(seconds: 3);
}
