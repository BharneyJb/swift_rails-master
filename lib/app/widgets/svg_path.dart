import 'dart:ui';

/// Reads the path data of an SVG file. Covers the commands our own artwork
/// uses: M, L, H, V, C, Q and Z, all with absolute positions.
Path parseSvgPath(String data) {
  final path = Path();
  var x = 0.0, y = 0.0;
  for (final part in RegExp(r'([A-Za-z])([^A-Za-z]*)').allMatches(data)) {
    final command = part[1]!;
    final n = [
      for (final number in RegExp(r'-?\d*\.?\d+').allMatches(part[2]!))
        double.parse(number[0]!),
    ];
    switch (command) {
      case 'Z':
        path.close();
      case 'H':
        for (final to in n) {
          path.lineTo(x = to, y);
        }
      case 'V':
        for (final to in n) {
          path.lineTo(x, y = to);
        }
      case 'M' || 'L':
        for (var i = 0; i < n.length; i += 2) {
          (x, y) = (n[i], n[i + 1]);
          // More points after a move are lines
          command == 'M' && i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
        }
      case 'Q':
        for (var i = 0; i < n.length; i += 4) {
          (x, y) = (n[i + 2], n[i + 3]);
          path.quadraticBezierTo(n[i], n[i + 1], x, y);
        }
      case 'C':
        for (var i = 0; i < n.length; i += 6) {
          (x, y) = (n[i + 4], n[i + 5]);
          path.cubicTo(n[i], n[i + 1], n[i + 2], n[i + 3], x, y);
        }
      default:
        throw FormatException('Unknown path command', command);
    }
  }
  return path;
}
