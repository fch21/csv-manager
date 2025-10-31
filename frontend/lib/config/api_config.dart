class ApiConfig {
  // Use environment variable for production, fallback to localhost for development
  static const String baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://localhost:3000/api',
  );
  
  static const int timeoutSeconds = 30;
}

