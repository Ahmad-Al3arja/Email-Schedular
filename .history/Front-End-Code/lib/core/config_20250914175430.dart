class Config {
  // Replace with your actual network IP
  static const String baseUrl = 'http://YOUR_IP_ADDRESS:5258';
  
  // Alternative: Make it configurable
  static String get baseUrl {
    // You can set this via environment or build configuration
    const String? customHost = String.fromEnvironment('API_HOST');
    return customHost != null 
        ? 'http://$customHost:5258' 
        : 'http://192.168.1.100:5258'; // Your IP here
  }
}