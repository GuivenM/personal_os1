import 'package:flutter_test/flutter_test.dart';
import 'package:personal_os/core/models/app_module.dart';

void main() {
  test('the catalog is Books, Journal, Vision & Goals and Quit tracker', () {
    expect(AppModule.catalog, [AppModule.books, AppModule.journal, AppModule.vision, AppModule.quit]);
  });

  test('every catalog module is pre-ticked at sign-up', () {
    expect(AppModule.catalog.every((m) => m.onByDefaultAtSignup), isTrue);
  });

  test('retired modules are not available but their ids still resolve', () {
    for (final id in ['learning', 'music', 'health', 'spiritual']) {
      final module = AppModule.fromId(id);
      expect(module, isNotNull);
      expect(module!.available, isFalse);
      expect(AppModule.catalog.contains(module), isFalse);
    }
    expect(AppModule.fromId('recap'), isNull); // the recap is not a module any more
  });
}
