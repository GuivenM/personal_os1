import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_module.dart';
import 'auth_service.dart';

/// Modules the signed-in user has switched on. `null` on the user means they
/// never chose (accounts that predate this feature): the whole catalog is on.
/// Retired modules never show up, even if an old saved choice contains them.
final enabledModulesProvider = Provider<Set<AppModule>>((ref) {
  final ids = ref.watch(authServiceProvider.select((s) => s.user?.modules));
  if (ids == null) return AppModule.catalog.toSet();
  return ids.map(AppModule.fromId).whereType<AppModule>().where((m) => m.available).toSet();
});
