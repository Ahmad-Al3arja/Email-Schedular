class Config {
  // Environment-based configuration
  static const String _developmentUrl = 'http://192.168.1.16:5258';
  static const String _productionUrl = 'https://your-domain.com/api'; // Replace with your actual domain

  // Automatically detect environment
  static const bool isProduction = bool.fromEnvironment('dart.vm.product');

  static String get baseUrl {
    return isProduction ? _productionUrl : _developmentUrl;
  }

  // For development, you can force production mode for testing
  static String get productionUrl => _productionUrl;
  static String get developmentUrl => _developmentUrl;
}
