import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n/i18n.dart';
import '../../core/i18n/language_provider.dart';
import '../../core/i18n/text.dart';
import '../../core/theme/app_theme.dart';

/// Choose the app language: follow the phone, or force English / French.
class LanguageScreen extends ConsumerWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(languagePreferenceProvider);

    Widget option(String? code, String label) {
      return RadioListTile<String?>(
        value: code,
        groupValue: selected,
        activeColor: AppColors.violet,
        title: Text(label),
        onChanged: (value) => ref.read(languagePreferenceProvider.notifier).choose(value),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(tr('Language'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 32),
        children: [
          option(null, 'System default'),
          // Language names stay in their own language.
          option('en', 'English'),
          option('fr', 'Français'),
        ],
      ),
    );
  }
}
