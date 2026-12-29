/// Mixes [amount] (0–1) of [target] into every hex colour found in [color],
/// which is either a `#rrggbb` string or a style expression containing some.
Object mixColors(Object color, String target, double amount) {
  if (color is List) {
    return [
      for (final part in color) mixColors(part as Object, target, amount),
    ];
  }
  if (color is! String || !color.startsWith('#')) return color;
  int channel(String hex, int i) =>
      int.parse(hex.substring(1 + i * 2, 3 + i * 2), radix: 16);
  final mixed = [
    for (var i = 0; i < 3; i++)
      (channel(color, i) * (1 - amount) + channel(target, i) * amount)
          .round()
          .toRadixString(16)
          .padLeft(2, '0'),
  ];
  return '#${mixed.join()}';
}
