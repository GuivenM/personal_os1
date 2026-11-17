import 'package:flutter/material.dart' hide Text;
import 'package:flutter/widgets.dart' as w show Text;

import 'i18n.dart';

/// Drop-in replacement for Flutter's `Text` that translates its string into
/// the active language (see [I18n]). Same constructor, `const`-friendly, so
/// existing screens only change their `material.dart` import to
/// `import 'package:flutter/material.dart' hide Text;`.
///
/// Anything that doesn't match a known UI text (user content, names, numbers)
/// is displayed untouched.
class Text extends StatelessWidget {
  const Text(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap,
  });

  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;

  @override
  Widget build(BuildContext context) {
    return w.Text(
      I18n.translate(data),
      style: style,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
      softWrap: softWrap,
    );
  }
}
