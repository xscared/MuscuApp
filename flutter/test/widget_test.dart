import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muscuapp/main.dart';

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
    expect(cats, containsAll(['Pectoraux', 'Dos', 'Jambes', 'Épaules', 'Bras', 'Abdos', 'Cardio']));
  });
}
