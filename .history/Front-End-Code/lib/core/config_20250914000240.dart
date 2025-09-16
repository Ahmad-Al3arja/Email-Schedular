import 'dart:html' as html;

class Config {
  static String get baseUrl {
    // Try to get from environment variable first
    const String? envUrl = String.fromEnvironment('API_BASE_URL');
    if (envUrl != null && envUrl.isNotEmpty) {
      return envUrl;
    }
    
    // Try to get from browser's current host
    try {
      final hostname = html.window.location.hostname;
      if (hostname.isNotEmpty && hostname != 'localhost') {
        return 'http://$hostname:5258';
      }
    } catch (e) {
      // Fallback if window is not available
    }
    
    // Final fallback
    return 'http://192.168.3.11:5258';
  }
}
