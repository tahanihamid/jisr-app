import 'package:web/web.dart' as web;

// Paints the browser parts around the app (the top bar of the phone, the page
// background) with the same color as the theme, so dark mode has no white strip.
void setBrowserColor(bool dark) {
  final color = dark ? '#121212' : '#FFFFFF';

  (web.document.documentElement as web.HTMLElement?)
      ?.style
      .backgroundColor = color;
  web.document.body?.style.backgroundColor = color;

  // the color of the top bar in phone browsers
  var meta = web.document.querySelector('meta[name="theme-color"]')
      as web.HTMLMetaElement?;
  if (meta == null) {
    meta = web.document.createElement('meta') as web.HTMLMetaElement;
    meta.name = 'theme-color';
    web.document.head?.append(meta);
  }
  meta.content = color;
}
