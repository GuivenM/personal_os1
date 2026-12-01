import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/i18n/i18n.dart';
import '../../core/i18n/text.dart';
import '../../core/models/book_phases_model.dart';
import '../../core/services/auth_service.dart';
import '../../core/theme/app_theme.dart';
import 'providers/books_providers.dart';

class _Draft {
  _Draft({required this.id, required this.key, required this.name});

  final int id; // identifies the row while editing
  final int? key; // null = a group created now
  String name;
}

/// Organize your books your way: add, rename, reorder and delete groups, and
/// choose the word used for them ("Phase", "Shelf", "Level"...).
class BookPhasesScreen extends ConsumerStatefulWidget {
  const BookPhasesScreen({super.key});

  @override
  ConsumerState<BookPhasesScreen> createState() => _BookPhasesScreenState();
}

class _BookPhasesScreenState extends ConsumerState<BookPhasesScreen> {
  final _label = TextEditingController(text: 'Phase');
  final List<_Draft> _items = [];
  int _nextId = 0;
  bool _loaded = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    BookPhases current;
    try {
      current = await ref.read(bookPhasesProvider.future);
    } catch (_) {
      current = BookPhases.fallback();
    }
    if (!mounted) return;
    setState(() {
      _label.text = current.label;
      _items
        ..clear()
        ..addAll([for (final p in current.phases) _Draft(id: _nextId++, key: p.key, name: p.name)]);
      _loaded = true;
    });
  }

  Future<String?> _askName({String initial = '', required String title}) {
    final controller = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 60,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(labelText: tr('Name')),
          onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('Save')),
        ],
      ),
    );
  }

  Future<void> _add() async {
    final name = await _askName(title: 'New group');
    if (name == null || name.isEmpty) return;
    setState(() => _items.add(_Draft(id: _nextId++, key: null, name: name)));
  }

  Future<void> _rename(_Draft item) async {
    final name = await _askName(initial: item.name, title: 'Rename group');
    if (name == null || name.isEmpty) return;
    setState(() => item.name = name);
  }

  Future<void> _delete(_Draft item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete "${item.name}"?'),
        content: const Text('Books in a deleted group become Unsorted.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: AppColors.rouge)),
          ),
        ],
      ),
    );
    if (ok == true) setState(() => _items.remove(item));
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(booksApiProvider).savePhases(
            label: _label.text.trim(),
            phases: [
              for (final it in _items) {if (it.key != null) 'key': it.key, 'name': it.name},
            ],
          );
      ref.invalidate(bookPhasesProvider);
      ref.invalidate(booksListProvider);
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      setState(() => _error = 'Could not save the groups: ${e.message}');
    } catch (e) {
      setState(() => _error = 'Could not save the groups: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Organize your books'),
        actions: [
          TextButton(onPressed: (_saving || !_loaded) ? null : _save, child: const Text('Save')),
        ],
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                  child: TextField(
                    controller: _label,
                    maxLength: 30,
                    decoration: InputDecoration(
                      labelText: tr('Group name (e.g. Phase, Shelf, Level)'),
                      helperText: tr('Leave empty to show only the names.'),
                    ),
                  ),
                ),
                Expanded(
                  child: _items.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(32),
                            child: Text(
                              'No groups yet. Add the first one below.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AppColors.textMuted),
                            ),
                          ),
                        )
                      : ReorderableListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          itemCount: _items.length,
                          onReorder: (oldIndex, newIndex) => setState(() {
                            if (newIndex > oldIndex) newIndex -= 1;
                            _items.insert(newIndex, _items.removeAt(oldIndex));
                          }),
                          itemBuilder: (context, i) {
                            final item = _items[i];
                            return ListTile(
                              key: ValueKey(item.id),
                              leading: ReorderableDragStartListener(
                                index: i,
                                child: const Icon(Icons.drag_handle, color: AppColors.textMuted),
                              ),
                              title: Text(item.name),
                              onTap: () => _rename(item),
                              trailing: IconButton(
                                tooltip: tr('Delete'),
                                icon: const Icon(Icons.delete_outline, color: AppColors.rouge),
                                onPressed: () => _delete(item),
                              ),
                            );
                          },
                        ),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(_error!, style: const TextStyle(color: AppColors.rouge, fontSize: 13)),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _saving ? null : _add,
                      icon: const Icon(Icons.add),
                      label: const Text('Add a group'),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
