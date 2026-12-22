/// About how wide [s] comes out in a plain sans-serif, relative to its
/// height. For laying out what is drawn around a text, where the font isn't
/// known.
double approximateTextWidth(String s) {
  var w = 0.0;
  for (final c in s.split('')) {
    w += switch (c) {
      '.' || ',' || ' ' || ':' || "'" || 'I' || 'i' || 'l' || '|' => 0.4,
      '-' || '(' || ')' || '/' || '°' => 0.5,
      'M' || 'W' || 'm' => 1.15,
      _ when c.toUpperCase() == c && c.toLowerCase() != c => 0.95,
      _ => 0.78,
    };
  }
  return w;
}
