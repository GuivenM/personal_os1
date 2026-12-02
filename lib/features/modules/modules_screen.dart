import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/app_module.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/modules_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/i18n/text.dart';

/// Choose which optional parts of the app you see. Nothing is deleted when
/// a module is switched off: its data stays and comes back when you
/// switch it on again.
class ModulesScreen extends ConsumerStatefulWidget {
  const ModulesScreen({super.key});

  @override
  ConsumerState<ModulesScreen> createState() => _ModulesScreenState();
}

class _ModulesScreenState extends ConsumerState<ModulesScreen> {
  bool _saving = false;

  Future<void> _toggle(AppModule module, bool on) async {
    final current = ref.read(enabledModulesProvider);
    final next = {...current};
    on ? next.add(module) : next.remove(module);

    setState(() => _saving = true);
    try {
      await ref.read(authServiceProvider.notifier).setModules(next);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Couldn't save: $e")),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = ref.watch(enabledModulesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Modules')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 14),
            child: Text(
              'Only keep what is useful to you. Dashboard and Planning are always on. '
              'Switching a module off hides it; your data is kept.',
              style: TextStyle(color: AppColors.textSecondary, height: 1.4),
            ),
          ),
          for (final module in AppModule.catalog)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borderGlass),
                ),
                child: SwitchListTile(
                  value: enabled.contains(module),
                  activeColor: AppColors.violet,
                  onChanged: _saving ? null : (on) => _toggle(module, on),
                  secondary: Icon(module.icon, color: AppColors.violet),
                  title: Text(module.label, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(module.description, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
