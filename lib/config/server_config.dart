/// Backend URLs and app secret (must match linguaserver APP_SECRET_KEY).
class ServerConfig {
  ServerConfig._();

  static const String baseUrl = 'https://orthophyric-diphtheritically-aimee.ngrok-free.dev';
  static const String groqProxyUrl = '$baseUrl/api/groq';
  static const String appSecretKey = 'linguavibe_prod_x7k2m9q4w';
}
