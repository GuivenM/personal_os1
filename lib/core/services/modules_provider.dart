import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_module.dart';
import 'auth_service.dart';

/// Modules the signed-in user has switched on. `null` on the user means they
/// never chose (accounts that predate this feature): everything stays on.
final enabledModulesProvider = Provider<Set<AppModule>>((ref) {
  final ids = ref.watch(authServiceProvider.select((s) => s.user?.modules));
  if (ids == null) return AppModule.values.toSet();
  return ids.map(AppModule.fromId).whereType<AppModule>().toSet();
});
