import 'package:flutter/widgets.dart';

/// Phosphor Light glyphs from the bundled font. The published package is not
/// used because it extends [IconData], which is final in current Flutter.
abstract final class AppIcons {
  static const String _family = 'PhosphorLight';

  static const IconData house = IconData(0xe2c2, fontFamily: _family);
  static const IconData clock = IconData(0xe19a, fontFamily: _family);
  static const IconData book = IconData(0xe8f2, fontFamily: _family);
  static const IconData heart = IconData(0xe2a8, fontFamily: _family);
  static const IconData more = IconData(0xe1fe, fontFamily: _family);
  static const IconData gear = IconData(0xe270, fontFamily: _family);
  static const IconData envelope = IconData(0xe218, fontFamily: _family);
  static const IconData check = IconData(0xe182, fontFamily: _family);
  static const IconData checkCircle = IconData(0xe184, fontFamily: _family);
  static const IconData xCircle = IconData(0xe4f8, fontFamily: _family);
  static const IconData close = IconData(0xe4f6, fontFamily: _family);
  static const IconData undo = IconData(0xe038, fontFamily: _family);
  static const IconData plus = IconData(0xe3d4, fontFamily: _family);
  static const IconData minus = IconData(0xe32a, fontFamily: _family);
  static const IconData trash = IconData(0xe4a6, fontFamily: _family);
  static const IconData mapPin = IconData(0xe316, fontFamily: _family);
  static const IconData bell = IconData(0xe0ce, fontFamily: _family);
  static const IconData share = IconData(0xe408, fontFamily: _family);
  static const IconData info = IconData(0xe2ce, fontFamily: _family);
  static const IconData warning = IconData(0xe4e0, fontFamily: _family);
  static const IconData moon = IconData(0xe58e, fontFamily: _family);

  /// Points in the reading direction: left in Arabic.
  static const IconData forward = IconData(
    0xe13a,
    fontFamily: _family,
    matchTextDirection: true,
  );
}
