import 'dart:js_interop';

@JS('ebLoadGoogleMaps')
external void _ebLoadGoogleMaps(JSString apiKey);

/// Loads the Google Maps JavaScript API (defined in web/index.html) with the key
/// that the admin panel sends in the config, so the web map needs no hardcoded key.
void loadGoogleMapsScript(String apiKey) => _ebLoadGoogleMaps(apiKey.toJS);
