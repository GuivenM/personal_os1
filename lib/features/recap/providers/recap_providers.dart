import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/month_recap_model.dart';
import '../../../core/services/auth_service.dart';

/// Months that have data, newest first. The current month is always listed
/// (as a preview) so there is something to open early in the month.
final recapMonthsProvider = FutureProvider.autoDispose<List<RecapMonth>>((ref) async {
  final months = await ref.read(recapApiProvider).getMonths();
  final current = monthKey(DateTime.now());
  if (months.any((m) => m.month == current)) return months;
  return [RecapMonth(month: current, doneBlocks: 0, completed: false), ...months];
});

final monthRecapProvider = FutureProvider.autoDispose.family<MonthRecap, String>((ref, month) {
  return ref.read(recapApiProvider).getRecap(month);
});

String recapSeenKey(String month) => 'recap_seen_$month';

/// The month whose recap is "ready" and not watched yet: only in the first
/// days of a month, and only if last month has data. Null otherwise (or offline).
final recapBannerMonthProvider = FutureProvider.autoDispose<String?>((ref) async {
  final now = DateTime.now();
  if (now.day > 10) return null;

  final key = monthKey(DateTime(now.year, now.month - 1, 1));
  final storage = ref.read(storageServiceProvider);
  if (await storage.readCache(recapSeenKey(key)) != null) return null;

  try {
    final months = await ref.read(recapApiProvider).getMonths();
    return months.any((m) => m.month == key && m.completed) ? key : null;
  } catch (_) {
    return null;
  }
});
