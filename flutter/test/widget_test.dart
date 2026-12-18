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

  test('catalogue couvre les catégories Kotlin', () {
    final cats = catalogue.map((e) => e.categorie).toSet();
    expect(cats, containsAll(['Pectoraux', 'Dos', 'Jambes', 'Épaules', 'Bras', 'Abdos', 'Cardio']));
  });
}

