import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:personal_os/core/models/month_recap_model.dart';

void check(String name, bool condition) =>
    expect(condition, isTrue, reason: name);
void main() {
  test('month recap model', () {
    final json = jsonDecode(
      '{"month":"2026-10","partial":false,"has_data":true,"blocks":{"done":48,"total":93,"rate":0.516,"perfect_days":0,"prev_done":15,"prev_rate":0.167},"best_streak":6,"weekdays":{"best":{"dow":0,"rate":0.667},"worst":{"dow":4,"rate":0}},"books":{"finished":[{"title":"A","author":"B"}],"reading":[]},"quit":{"cravings_held":2,"slips":1,"longest_clean_days":21},"journal":{"entries":3},"health":{"days_logged":0},"learning_minutes":120,"music_minutes":0,"spiritual_days":0,"ai":"  Nice month.  "}',
    ) as Map<String, dynamic>;
    final r = MonthRecap.fromJson(json);
    check(
      'blocks parsed',
      r.blocksDone == 48 &&
          r.blocksTotal == 93 &&
          r.blocksRate == 0.516 &&
          r.prevDone == 15,
    );
    check(
      'weekdays parsed (rate 0 is kept, not null)',
      r.bestWeekday == 0 && r.worstWeekday == 4 && r.worstWeekdayRate == 0.0,
    );
    check(
      'quit parsed',
      r.quitCleanDays == 21 && r.quitCravingsHeld == 2 && r.quitSlips == 1,
    );
    check(
      'books, journal, learning',
      r.finishedBooks.single.title == 'A' &&
          r.journalEntries == 3 &&
          r.learningMinutes == 120,
    );
    check('AI note trimmed', r.ai == 'Nice month.');
    final empty = MonthRecap.fromJson({
      'month': '2026-10',
      'has_data': false,
      'blocks': {},
      'weekdays': {'best': null, 'worst': null},
      'quit': null,
      'ai': null,
    });
    check(
      'empty month: no weekday, no quit, no AI',
      empty.bestWeekday == null &&
          empty.quitCleanDays == null &&
          empty.ai == null &&
          !empty.hasData,
    );
    check(
      'blank AI note is null',
      MonthRecap.fromJson({'ai': '   '}).ai == null,
    );
    check(
      'month name / year / weekday helpers',
      monthNameOf('2026-10') == 'October' &&
          yearOf('2026-10') == '2026' &&
          weekdayNameOf(4) == 'Friday' &&
          monthKey(DateTime(2026, 3, 9)) == '2026-03',
    );
    check(
      'weird month keys do not crash',
      monthNameOf('') == 'January' && monthNameOf('2026-13') == 'December',
    );
  });
}
