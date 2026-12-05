import 'package:flutter_test/flutter_test.dart';
import 'package:personal_os/core/i18n/i18n.dart';

void main() {
  group('French', () {
    setUp(() => I18n.configureResolved('fr'));

    test('sign-up and module picker texts', () {
      expect(I18n.translate('Decide later'), 'Décider plus tard');
      expect(I18n.translate('3 picked'), '3 choisi(s)');
      expect(I18n.translate('Enter a valid email address'), 'Saisis une adresse email valide');
    });

    test('exact texts', () {
      expect(I18n.translate('Save'), 'Enregistrer');
      expect(I18n.translate('Dashboard'), 'Tableau de bord');
    });

    test('dynamic texts keep their numbers and translate their parts', () {
      expect(I18n.translate('Next: 14 days · 3 to go'), 'Prochain : 14 jours · encore 3');
      expect(I18n.translate('days clean'), 'jours sans rechute');
      expect(I18n.translate('Phase 2 · Building yourself'), 'Phase 2 · Se construire');
      expect(I18n.translate('Copy Monday to…'), 'Copier lundi vers…');
      expect(I18n.translate('Last 17 weeks'), '17 dernières semaines');
      expect(I18n.translate('2 change(s) waiting to sync.'), '2 modification(s) en attente de synchronisation.');
      expect(I18n.translate('Sync now'), 'Synchroniser');
      expect(I18n.translate('Unsorted'), 'Sans catégorie');
      expect(I18n.translate('Your October recap is ready'), 'Ton récap est prêt : octobre');
      expect(I18n.translate('You completed 52% of your Friday blocks.'), 'Tu as réalisé 52 % de tes blocs du vendredi.');
      expect(I18n.translate('That is 33 more than last month.'), "C'est 33 de plus que le mois dernier.");
      expect(I18n.translate('48 blocks done'), '48 blocs terminés');
      expect(I18n.translate('Phase 3 · Building yourself'), 'Phase 3 · Se construire');
      expect(I18n.translate('Mon 16 Nov · 4/6 blocks'), 'Mon 16 Nov · 4/6 blocs');
      expect(I18n.translate('Ready: 12 block(s) will be created (Mon 3, Tue 2).'),
          'Prêt : 12 bloc(s) seront créés (Lun 3, Mar 2).');
    });

    test('user content is never touched', () {
      expect(I18n.translate('My own journal entry about the day'), 'My own journal entry about the day');
      expect(I18n.translate('ninja'), 'ninja');
      expect(I18n.translate('12:30'), '12:30');
    });

    test('tr fills placeholders', () {
      expect(I18n.tr('Next: {0} days', [5]), 'Next: 5 days'); // no French entry: falls back to the key
    });
  });

  group('English (French source texts and API messages)', () {
    setUp(() => I18n.configureResolved('en'));

    test('translates French sources', () {
      expect(I18n.translate('Réessayer'), 'Retry');
      expect(I18n.translate('Novembre'), 'November');
      expect(I18n.translate('5j'), '5d');
      expect(I18n.translate('Identifiants incorrects.'), 'Incorrect username or password.');
    });

    test('English text is left alone', () {
      expect(I18n.translate('Save'), 'Save');
    });
  });

  test('language choice: explicit choice beats the phone, unsupported falls back to English', () {
    I18n.configure(preference: 'fr', deviceLanguage: 'en');
    expect(I18n.lang, 'fr');
    I18n.configure(preference: null, deviceLanguage: 'fr');
    expect(I18n.lang, 'fr');
    I18n.configure(preference: null, deviceLanguage: 'de');
    expect(I18n.lang, 'en');
  });
}
