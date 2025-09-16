class Config {
  static String get baseUrl {
    // Try to get from environment variable first, fallback to hardcoded value
    const String? envUrl = String.fromEnvironment('API_BASE_URL');
    return envUrl ?? 'http://192.168.3.11:5258';
  }
}
