import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';

import '../../core/i18n/text.dart';
import '../../core/models/app_module.dart';
import '../../core/theme/app_theme.dart';

/// Big, tappable cards to pick modules, in the spirit of the "pick your
/// artists" or server-interest screens: each card has its own colour and a
/// one-line pitch, springs a little when tapped and shows a check when picked.
class ModulePicker extends StatelessWidget {
  const ModulePicker({super.key, required this.selected, required this.onToggle});

  final Set<AppModule> selected;
  final ValueChanged<AppModule> onToggle;

  Widget _card(AppModule module) => _ModuleCard(
        module: module,
        selected: selected.contains(module),
        onTap: () {
          HapticFeedback.selectionClick();
          onToggle(module);
        },
      );

  /// Two cards per row. Each row is as tall as its tallest card, so nothing
  /// overflows whatever the phone's font size is, and both cards of a row match.
  @override
  Widget build(BuildContext context) {
    final modules = AppModule.catalog;
    final rows = <Widget>[];
    for (var i = 0; i < modules.length; i += 2) {
      if (i > 0) rows.add(const SizedBox(height: 12));
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _card(modules[i])),
              const SizedBox(width: 12),
              Expanded(child: i + 1 < modules.length ? _card(modules[i + 1]) : const SizedBox.shrink()),
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({required this.module, required this.selected, required this.onTap});

  final AppModule module;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = module.color;
    return AnimatedScale(
      scale: selected ? 1.0 : 0.97,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutBack,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: selected ? color.withOpacity(0.10) : AppColors.surface,
          borderRadius: BorderRadius.circular(22),
          // Same width selected or not, so nothing shifts when the colour changes.
          border: Border.all(color: selected ? color : AppColors.borderGlass, width: 2),
          boxShadow: [
            BoxShadow(
              color: selected ? color.withOpacity(0.28) : const Color(0xFF1C1C24).withOpacity(0.05),
              blurRadius: selected ? 20 : 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Stack(
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        height: 50,
                        width: 50,
                        decoration: BoxDecoration(
                          color: color.withOpacity(selected ? 0.22 : 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(module.icon, color: color, size: 26),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        module.label,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        module.pitch.isEmpty ? module.description : module.pitch,
                        style: const TextStyle(fontSize: 12.5, height: 1.35, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                  Positioned(top: 0, right: 0, child: _Tick(selected: selected, color: color)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Empty ring that fills with a check (with a little bounce) when picked.
class _Tick extends StatelessWidget {
  const _Tick({required this.selected, required this.color});

  final bool selected;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 26,
      width: 26,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.borderGlass, width: 2),
            ),
          ),
          AnimatedScale(
            scale: selected ? 1 : 0,
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutBack,
            child: Container(
              decoration: BoxDecoration(shape: BoxShape.circle, color: color),
              child: const Icon(Icons.check, size: 16, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
