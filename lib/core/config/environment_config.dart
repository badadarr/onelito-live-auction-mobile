class EnvironmentConfig {
  final String baseUrl;
  final String reverbAppKey;
  final String reverbHost;
  final int reverbPort;
  final bool reverbUseTLS;

  const EnvironmentConfig({
    required this.baseUrl,
    required this.reverbAppKey,
    required this.reverbHost,
    required this.reverbPort,
    required this.reverbUseTLS,
  });

  // Development environment matching DevBadar server (192.168.100.211:8000 & Reverb 8080)
  static const dev = EnvironmentConfig(
    baseUrl: 'http://192.168.100.211:8000/api/v1',
    reverbAppKey: 'onelitokoiauctionkey',
    reverbHost: '192.168.100.211',
    reverbPort: 8080,
    reverbUseTLS: false,
  );

  // Production environment
  static const prod = EnvironmentConfig(
    baseUrl: 'https://api.onelito.id/api/v1',
    reverbAppKey: 'onelitokoiauctionkey',
    reverbHost: 'ws.onelito.id',
    reverbPort: 443,
    reverbUseTLS: true,
  );
}
