/// Backend URLs and app secret (must match linguaserver APP_SECRET_KEY).
class ServerConfig {
  ServerConfig._();

  static const String baseUrl = 'https://api.gidcam.online';
  static const String groqProxyUrl = '$baseUrl/api/groq';
  static const String appSecretKey = String.fromEnvironment(
    'APP_SECRET_KEY',
    defaultValue: '',
  );

  static const String supportTelegramUrl = String.fromEnvironment(
    'SUPPORT_TG_URL',
    defaultValue: 'https://t.me/Lingua_support',
  );
}
