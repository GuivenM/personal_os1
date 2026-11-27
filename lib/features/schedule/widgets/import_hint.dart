import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/i18n/text.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/i18n/i18n.dart';

/// Shown at the top of Planning until dismissed: you can import a schedule
/// you already keep in a spreadsheet (Google Sheets, Excel, CSV).
class ImportHint extends ConsumerStatefulWidget {
  const ImportHint({super.key, required this.onShowMe});

  /// Opens the tab where the Import button lives.
  final VoidCallback onShowMe;

  @override
  ConsumerState<ImportHint> createState() => _ImportHintState();
}

class _ImportHintState extends ConsumerState<ImportHint> {
  static const _key = 'hint_import_dismissed';

  bool _visible = false;

  @override
  void initState() {
    super.initState();
    ref.read(storageServiceProvider).readCache(_key).then((value) {
      if (mounted && value == null) setState(() => _visible = true);
    });
  }

  Future<void> _dismiss() async {
    setState(() => _visible = false);
    await ref.read(storageServiceProvider).writeCache(_key, '1');
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 8),
      decoration: BoxDecoration(
        color: AppColors.violet.withAlpha(26),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.violet.withAlpha(80)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(Icons.upload_file_outlined, size: 20, color: AppColors.violet),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Already have your schedule in a spreadsheet?', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                const SizedBox(height: 4),
                const Text(
                  'Import it from Google Sheets, Excel or a CSV: copy the cells, then Edit → Import.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.3),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () {
                      widget.onShowMe();
                      _dismiss();
                    },
                    child: const Text('Show me'),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: tr('Dismiss'),
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.close, size: 18),
            onPressed: _dismiss,
          ),
        ],
      ),
    );
  }
}
