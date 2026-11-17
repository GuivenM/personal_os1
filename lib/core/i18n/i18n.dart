import 'translations.dart';

/// Tiny dependency-free translation engine.
///
/// The app's source language is English, so English text IS the key. A text
/// without an entry is shown as is: a missing translation never breaks a
/// screen. French entries live in `translations.dart`.
///
/// Dynamic texts ("12 blocks left") use patterns with `{0}` (any text) and
/// `{#0}` (digits) placeholders; the captured parts are translated too.
class I18n {
  I18n._();

  static const List<String> supported = ['en', 'fr'];

  /// Active UI language code.
  static String lang = 'en';

  /// User's choice: `null` = follow the phone, otherwise a code in [supported].
  static String? preference;

  static final Map<String, String> _cache = {};
  static final Map<String, List<_Rule>> _rules = {};

  /// Picks the language: the user's choice if any, else the phone's language
  /// when supported, else English.
  static void configure({String? preference, required String deviceLanguage}) {
    I18n.preference = supported.contains(preference) ? preference : null;
    final device = deviceLanguage.toLowerCase();
    lang = I18n.preference ?? (supported.contains(device) ? device : 'en');
    _cache.clear();
  }

  /// Applies an already resolved language (used by the notification isolate).
  static void configureResolved(String? resolved) {
    lang = supported.contains(resolved) ? resolved! : 'en';
    _cache.clear();
  }

  /// Translates [key] and fills `{0}`, `{1}`... with [args].
  static String tr(String key, [List<Object?> args = const []]) {
    var s = translate(key);
    for (var i = 0; i < args.length; i++) {
      s = s.replaceAll('{$i}', '${args[i]}');
    }
    return s;
  }

  /// Exact match first, then patterns; unchanged when nothing matches.
  static String translate(String text) {
    if (text.isEmpty) return text;
    final cached = _cache[text];
    if (cached != null) return cached;

    final result = _translate(text);
    if (_cache.length > 3000) _cache.clear();
    _cache[text] = result;
    return result;
  }

  static String _translate(String text) {
    final exact = _exactTable()[text];
    if (exact != null) return exact;

    for (final rule in _rulesFor(lang)) {
      final m = rule.regex.firstMatch(text);
      if (m == null) continue;
      var out = rule.template;
      for (var i = 0; i < rule.groups; i++) {
        out = out.replaceAll('{$i}', translate(m.group(i + 1)!)).replaceAll('{#$i}', m.group(i + 1)!);
      }
      return out;
    }
    return text;
  }

  static Map<String, String> _exactTable() {
    switch (lang) {
      case 'fr':
        return kFrExact;
      case 'en':
        return kEnExact;
      default:
        return const {};
    }
  }

  static List<_Rule> _rulesFor(String language) {
    return _rules.putIfAbsent(language, () {
      final source = language == 'fr' ? kFrPatterns : (language == 'en' ? kEnPatterns : const <List<String>>[]);
      return [for (final p in source) _Rule.compile(p[0], p[1])];
    });
  }
}

class _Rule {
  _Rule(this.regex, this.template, this.groups);

  final RegExp regex;
  final String template;
  final int groups;

  static final RegExp _placeholder = RegExp(r'\{(#?)(\d+)\}');

  static _Rule compile(String pattern, String template) {
    final buffer = StringBuffer('^');
    var last = 0;
    var groups = 0;
    for (final m in _placeholder.allMatches(pattern)) {
      buffer.write(RegExp.escape(pattern.substring(last, m.start)));
      buffer.write(m.group(1) == '#' ? r'(\d+)' : '(.+?)');
      groups++;
      last = m.end;
    }
    buffer.write(RegExp.escape(pattern.substring(last)));
    buffer.write(r'$');
    return _Rule(RegExp(buffer.toString(), dotAll: true), template, groups);
  }
}

/// Shorthand: `tr('Save')`, `tr('Next: {0} days', [n])`.
String tr(String key, [List<Object?> args = const []]) => I18n.tr(key, args);
