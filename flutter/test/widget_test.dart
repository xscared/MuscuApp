import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muscuapp/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('affiche accueil et navigation', (tester) async {
    await tester.pumpWidget(const MuscuApp());
    expect(find.textContaining('HAUT'), findsWidgets);
    expect(find.text('Exercices'), findsOneWidget);
    expect(find.text('Calendrier'), findsOneWidget);
    expect(find.text('Stats'), findsOneWidget);
  });

  testWidgets('bouton Nouvelle séance visible et création libre',
      (tester) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MuscuApp());
    await tester.pumpAndSettle();
    expect(find.text('NOUVELLE SÉANCE'), findsOneWidget);
    await tester.tap(find.text('NOUVELLE SÉANCE'));
    await tester.pumpAndSettle();
    expect(find.text('Séance libre vide'), findsOneWidget);
    expect(find.text('Haut 1'), findsWidgets);
    await tester.enterText(find.byType(TextField), 'Bras test');
    await tester.drag(find.byType(ListView).last, const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Développé assis machine').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('ENREGISTRER LA SÉANCE'));
    await tester.pumpAndSettle();
    expect(find.text('BRAS TEST'), findsOneWidget);
  });

  test('catalogue couvre les catégories Kotlin', () {
    final cats = catalogue.map((e) => e.categorie).toSet();
    expect(
        cats,
        containsAll([
          'Pectoraux',
          'Dos',
          'Jambes',
          'Épaules',
          'Bras',
          'Abdos',
          'Cardio'
        ]));
  });

  test('suggestions: 8 séances, exercices du catalogue, prescriptions', () {
    expect(suggestions, hasLength(8));
    final slugs = catalogue.map((e) => e.slug).toSet();
    for (final suggestion in suggestions) {
      expect(suggestion.exercices.length, greaterThanOrEqualTo(4),
          reason: suggestion.titre);
      for (final e in suggestion.exercices) {
        expect(slugs, contains(e.slug),
            reason: '${suggestion.titre}/${e.slug}');
        expect(e.series, greaterThan(0));
        expect(e.reps, greaterThan(0));
      }
      final seance = suggestion.versSeance(DateTime(2026, 12, 18));
      expect(seance.dureeMin, suggestion.dureeMin);
      // Échauffement + séries prescrites, reps conservées.
      expect(seance.exercices.first.series.length,
          suggestion.exercices.first.series + 1);
      expect(seance.exercices.first.series.last.reps,
          suggestion.exercices.first.reps);
    }
  });

  test('contexte vendredi: Haut 2, jambes lourdes en dernier', () {
    final vendredi = DateTime(2026, 12, 18); // vendredi
    expect(vendredi.weekday, DateTime.friday);
    expect(texteContexteSuggestions(vendredi), contains('Haut 2 prévu'));
    expect(texteContexteSuggestions(vendredi), contains('Bas 2 demain'));
    final ordre = suggestionsOrdonnees(vendredi);
    expect(ordre.last.id, 'legs');
    expect(ordre.first.id, isIn(['push', 'pull', 'haut']));
    final legs = suggestions.firstWhere((x) => x.id == 'legs');
    expect(badgeSuggestion(legs, vendredi), contains('BAS 2'));
  });

  testWidgets('suggestions sur Accueil: lancer Push ouvre la séance live',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MuscuApp());
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('SUGGESTIONS'));
    await tester.pumpAndSettle();
    expect(find.textContaining('PRÊTES À LANCER'), findsOneWidget);
    final lancer = find.byKey(const Key('suggestion-lancer-push'));
    await tester.ensureVisible(lancer);
    await tester.pumpAndSettle();
    await tester.tap(lancer);
    await tester.pumpAndSettle();
    // Flux live existant: titre, exercices, bouton TERMINER (confirmation).
    expect(find.text('PUSH'), findsOneWidget);
    expect(find.text('Développé couché barre'), findsOneWidget);
    expect(find.text('TERMINER'), findsOneWidget);
    await tester.tap(find.text('TERMINER'));
    await tester.pumpAndSettle();
    expect(find.text('Terminer la séance ?'), findsOneWidget);
    await tester.tap(find.text('ANNULER'));
    await tester.pumpAndSettle();
    expect(find.text('PUSH'), findsOneWidget);
  });

  testWidgets('ajouter une suggestion au programme (jour + persistance)',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MuscuApp());
    await tester.pumpAndSettle();
    final ajouter = find.byKey(const Key('suggestion-ajouter-maison'));
    await tester.ensureVisible(ajouter);
    await tester.pumpAndSettle();
    await tester.tap(ajouter);
    await tester.pumpAndSettle();
    expect(find.text('Quel jour dans ton programme ?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('suggestion-jour-1'))); // lundi
    await tester.pumpAndSettle();
    expect(find.textContaining('ajoutée le LUN'), findsOneWidget);
    final sp = await SharedPreferences.getInstance();
    final brut = sp.getString('seances_perso') ?? '';
    expect(brut, contains('Express maison'));
    expect(brut, contains('pushup'));
    expect(brut, contains('"dureeMin":25'));
  });

  test('packs: bibliothèque filtrable salle/maison, durées, types', () {
    expect(packsProgrammes.length, greaterThanOrEqualTo(14));
    expect(packsProgrammes.where((p) => p.lieu == 'Maison').length,
        greaterThanOrEqualTo(3));
    expect(packsProgrammes.where((p) => p.dureeMin == 30), isNotEmpty);
    expect(packsProgrammes.where((p) => p.dureeMin == 90), isNotEmpty);
    expect(packsProgrammes.where((p) => p.type == 'PPL').length,
        greaterThanOrEqualTo(3));
    expect(packsProgrammes.map((p) => p.jours).toSet(),
        containsAll([2, 3, 4, 5, 6]));
    final slugs = catalogue.map((e) => e.slug).toSet();
    for (final pack in packsProgrammes) {
      expect(pack.seances.length, pack.jours, reason: pack.titre);
      for (final sp in pack.seances) {
        expect(sp.jour, inInclusiveRange(1, 7));
        expect(sp.seance.exercices.length, greaterThanOrEqualTo(4),
            reason: '${pack.titre}/${sp.seance.titre}');
        expect(sp.seance.reposSec, greaterThan(0));
        for (final e in sp.seance.exercices) {
          expect(slugs, contains(e.slug), reason: '${pack.titre}/${e.slug}');
        }
      }
    }
  });

  testWidgets('programmes: filtrer Maison puis 30 min, ouvrir un pack',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MuscuApp());
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('ouvrir-programmes')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ouvrir-programmes')));
    await tester.pumpAndSettle();
    expect(find.text('PACKS COMPLETS HEBDOMADAIRES'), findsOneWidget);
    await tester.tap(find.byKey(const Key('filtre-LIEU-Maison')));
    await tester.pumpAndSettle();
    expect(find.textContaining('MAISON SANS MATÉRIEL'), findsWidgets);
    await tester.tap(find.byKey(const Key('filtre-DURÉE PAR SÉANCE-30 min')));
    await tester.pumpAndSettle();
    expect(find.textContaining('MAISON EXPRESS 30 MIN'), findsWidgets);
    await tester.ensureVisible(find.byKey(const Key('pack-maison-30-4')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pack-maison-30-4')));
    await tester.pumpAndSettle();
    expect(find.text('SEMAINE TYPE'), findsOneWidget);
    expect(find.text('ADOPTER CE PACK'), findsOneWidget);
    expect(find.text('LANCER'), findsWidgets);
  });

  testWidgets('langue: EN puis ES traduisent navigation et accueil',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    addTearDown(() => Langue.code.value = 'fr');
    Langue.code.value = 'en';
    await tester.pumpWidget(const MuscuApp());
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Exercises'), findsOneWidget);
    expect(find.text('NEW WORKOUT'), findsOneWidget);
    Langue.code.value = 'es';
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('Inicio'), findsOneWidget);
    expect(find.text('Ejercicios'), findsOneWidget);
    expect(find.text('NUEVA SESIÓN'), findsOneWidget);
  });
}
