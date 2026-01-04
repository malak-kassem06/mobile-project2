class Config {
  static const String baseUrl = "http://application232.atwebpages.com/";
  static Uri getUri(String endpoint) {
    String url = baseUrl;
    if (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    if (endpoint.startsWith('/')) {
      endpoint = endpoint.substring(1);
    }
    return Uri.parse("$url/$endpoint");
  }
}
