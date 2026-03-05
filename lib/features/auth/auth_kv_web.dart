import 'dart:html' as html;

class AuthKeyValueStore {
  String? getString(String key) {
    return html.window.localStorage[key];
  }

  void setString(String key, String value) {
    html.window.localStorage[key] = value;
  }

  void remove(String key) {
    html.window.localStorage.remove(key);
  }
}

AuthKeyValueStore? createAuthKeyValueStore() {
  try {
    return AuthKeyValueStore();
  } catch (_) {
    return null;
  }
}
