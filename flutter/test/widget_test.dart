import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muscuapp/main.dart';
import 'package:shared_preferences/shared_preferences.dart';


FloatingActionButton boutonCentral(WidgetTester tester) =>
    tester.widget<FloatingActionButton>(find.byKey(const Key('nav-commencer')));

void expectBoutonRepos(WidgetTester tester) {
  final bouton = boutonCentral(tester);
  expect(bouton.backgroundColor, C.volt);
  expect(bouton.foregroundColor, C.noirSurVolt);
  expect((bouton.shape! as CircleBorder).side, BorderSide.none);
  expect(find.byIcon(Icons.play_arrow), findsWidgets);
  expect(find.byKey(const Key('indicateur-seance-en-cours')), findsNothing);
  final label = tester.widget<Text>(find.byKey(const Key('nav-commencer-label')));
  expect(label.data, 'COMMENCER');
  expect(label.style?.color, C.voltTexte);
}

void expectBoutonSeanceEnCours(WidgetTester tester) {
  final bouton = boutonCentral(tester);
  expect(bouton.backgroundColor, const Color(0xFF5B21B6));
  expect(bouton.foregroundColor, Colors.white);
  final side = (bouton.shape! as CircleBorder).side;
  expect(side.color, const Color(0xFF8B5CF6));
  expect(side.width, 3);
  expect(find.byIcon(Icons.fitness_center), findsOneWidget);
  final point = tester.widget<Container>(
      find.byKey(const Key('indicateur-seance-en-cours')));
  final decoration = point.decoration! as BoxDecoration;
  expect(decoration.color, C.volt);
  expect(decoration.shape, BoxShape.circle);
  expect((decoration.border! as Border).top.color, C.noirSurVolt);
  expect((decoration.border! as Border).top.width, 3);
  final label = tester.widget<Text>(find.byKey(const Key('nav-commencer-label')));
  expect(label.data, 'REPRENDRE');
  expect(label.style?.color, C.violetTexte);
}

/// Le point de séance pulse en continu dans l'app réelle : les
/// tests qui naviguent pendant une séance tournent en motion
/// réduite pour pouvoir pumpAndSettle. Le pulse lui-même est
/// couvert par un test dédié avec animations activées.
void motionReduitePourTest(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

void main() {
  setUp(() {
    // État global remis à zéro : les tests jours/thème mutent
    // joursPreferes et le mode, sans fuiter sur les suivants.
    joursPreferes = {2: 'Haut 1', 3: 'Bas 1', 5: 'Haut 2', 6: 'Bas 2'};
    ThemeMuscu.mode.value = ThemeMode.dark;
    C.clair = false;
  });

  testWidgets('affiche accueil et navigation', (tester) async {
    await tester.pumpWidget(const MuscuApp());
    // Séance du jour selon le weekday réel (HAUT/BAS/repos) : ne pas
    // supposer un vendredi, sinon le test casse le samedi.
    expect(find.textContaining('AUJOURD'), findsWidgets);
    expect(find.text('Accueil'), findsOneWidget);
    expect(find.text('Exercices'), findsOneWidget);
    expect(find.text('Calendrier'), findsOneWidget);
    expect(find.text('Stats'), findsOneWidget);
    // Centre = Commencer proéminent, plus de Réglages en bas à droite.
    expect(find.text('COMMENCER'), findsOneWidget);
    expect(find.byKey(const Key('nav-commencer')), findsOneWidget);
    expect(find.text('Réglages'), findsNothing);
    expect(find.byType(NavigationBar), findsNothing);
    // Réglages discrets en haut de l'accueil (engrenage).
    expect(find.byKey(const Key('ouvrir-reglages')), findsOneWidget);
    expect(find.byIcon(Icons.settings_outlined), findsOneWidget);
  });

  testWidgets('nav centrale: lance la séance du jour (vendredi Haut 2)',
      (tester) async {
    motionReduitePourTest(tester);
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
        home: Coquille(maintenant: DateTime(2026, 12, 18)))); // vendredi
    await tester.pumpAndSettle();
    // Bouton central surélevé par rapport aux onglets voisins.
    final centre = tester.getCenter(find.byKey(const Key('nav-commencer')));
    final accueil = tester.getCenter(find.byKey(const Key('nav-Accueil')));
    final stats = tester.getCenter(find.byKey(const Key('nav-Stats')));
    expect(centre.dx, greaterThan(accueil.dx));
    expect(centre.dx, lessThan(stats.dx));
    await tester.tap(find.byKey(const Key('nav-commencer')));
    await tester.pumpAndSettle();
    expect(find.text('HAUT 2'), findsOneWidget);
    expect(find.text('TERMINER'), findsOneWidget);
  });

  testWidgets('nav centrale jour de repos: choix sobre puis lancement',
      (tester) async {
    motionReduitePourTest(tester);
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    expect(seanceDuJour(DateTime(2026, 12, 14)), isNull); // lundi = repos
    expect(seanceDuJour(DateTime(2026, 12, 18)), 'Haut 2');
    await tester.pumpWidget(
        MaterialApp(home: Coquille(maintenant: DateTime(2026, 12, 14))));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('nav-commencer')));
    await tester.pumpAndSettle();
    expect(find.text('REPOS AUJOURD’HUI'), findsOneWidget);
    expect(find.text('Choisis une séance'), findsOneWidget);
    await tester.tap(find.byKey(const Key('centre-seance-Haut 1')));
    await tester.pumpAndSettle();
    expect(find.text('HAUT 1'), findsOneWidget);
    expect(find.text('TERMINER'), findsOneWidget);
  });

  testWidgets('réglages depuis le haut, langue via ligne discrète + feuille',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(() => Langue.code.value = 'fr');
    Langue.code.value = 'fr';
    await tester.pumpWidget(const MuscuApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ouvrir-reglages')));
    await tester.pumpAndSettle();
    expect(find.text('RÉGLAGES'), findsOneWidget);
    // Une seule ligne discrète, aucun gros bouton/chip de langue.
    expect(find.byKey(const Key('ligne-langue')), findsOneWidget);
    expect(find.text('Langue'), findsOneWidget);
    expect(find.text('Français'), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNothing);
    expect(find.text('English'), findsNothing);
    await tester.tap(find.byKey(const Key('ligne-langue')));
    await tester.pumpAndSettle();
    // Feuille basse sobre avec coche sur la langue courante.
    expect(find.byKey(const Key('langue-fr')), findsOneWidget);
    expect(find.byKey(const Key('langue-en')), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
    await tester.tap(find.byKey(const Key('langue-en')));
    await tester.pumpAndSettle();
    expect(Langue.code.value, 'en');
    expect(find.text('SETTINGS'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    final sp = await SharedPreferences.getInstance();
    expect(sp.getString('langue'), 'en');
    await tester.tap(find.byKey(const Key('retour-reglages')));
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('START'), findsWidgets); // nav centrale + suggestions
    expect(find.text('Settings'), findsNothing);
  });

  testWidgets('engrenage discret aussi sur Exercices/Calendrier/Stats',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MuscuApp());
    await tester.pumpAndSettle();
    for (final onglet in ['Exercices', 'Calendrier', 'Stats']) {
      await tester.tap(find.byKey(Key('nav-$onglet')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('ouvrir-reglages')), findsOneWidget,
          reason: onglet);
      expect(find.text('COMMENCER'), findsOneWidget, reason: onglet);
    }
    await tester.tap(find.byKey(const Key('ouvrir-reglages')));
    await tester.pumpAndSettle();
    expect(find.text('RÉGLAGES'), findsOneWidget);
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
    await tester.tap(find.byKey(const Key('jour-chip-7'))); // dimanche libre
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Développé assis machine').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('ENREGISTRER LA SÉANCE'));
    await tester.pumpAndSettle();
    expect(find.text('BRAS TEST'), findsOneWidget);
    // Rattachée au dimanche dans la semaine type, persistée.
    expect(joursPreferes[7], 'Bras test');
    final sp = await SharedPreferences.getInstance();
    expect(sp.getString('etat_v1'), contains('"7": "Bras test"'));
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
    motionReduitePourTest(tester);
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
    final brut = sp.getString('etat_v1') ?? '';
    expect(brut, contains('Express maison'));
    expect(brut, contains('pushup'));
    expect(brut, contains('"dureeMin": 25'));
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

  test(
      'i18n complète: aucun fragment français hors FR (packs, suggestions, dialogues)',
      () {
    addTearDown(() => Langue.code.value = 'fr');
    // Marqueurs français qui ne doivent jamais survivre hors FR.
    final marqueurs = RegExp(
        r'séance|semaine|jours|maison|haltères|matériel|débutant|intermédiaire|avancé|aujourd|demain|prévu|jambes|épaules|pectoraux|programme perso|ajoutée|adopté|enregistrée|annuler|terminer|réglages|exercices|muscles ciblés|échauffe|contrôle|bulle|arrière-plan|notifications quand|choisis|ton programme|ta semaine|ton énergie|sans aller|descente|charges|guidées|démarrer|fois par|grosses|groupe musculaire|alternés|courtes|gros volume|longues|aucun|paire|suffit|conservé|écrase|confirmation demandée|jours indiqués|veille de|évite|possible la|tout pour|réinitialiser|aucun programme|ces filtres|silhouette et vidéo|chaque fiche|mouvements|repos terminé|toi de jouer|en cours|fin dans|jambe',
        caseSensitive: false);
    final sources = <String>[
      for (final pack in packsProgrammes) ...[
        pack.titre,
        pack.description,
        pack.lieu,
        pack.type,
        pack.niveau,
        for (final sp in pack.seances) ...[
          sp.seance.titre,
          sp.seance.muscles,
          sp.seance.niveau,
        ],
      ],
      for (final sug in suggestions) ...[sug.titre, sug.muscles, sug.niveau],
      for (final e in catalogue) ...[e.nom, e.categorie, e.muscles],
      // Phrases dynamiques : contexte chaque jour de la semaine.
      for (var j = 14; j <= 20; j++)
        texteContexteSuggestions(DateTime(2026, 12, j)),
      'À PLACER LOIN DE BAS 2',
      'COMPATIBLE AVEC AUJOURD’HUI',
      'AJOUTER « Push »',
      '« Push » ajoutée le LUN à ton programme.',
      'Adopter « PPL 3 jours » ?',
      '3 séances/semaine (lundi, mercredi, vendredi), 60 min par séance.\n\nTon programme perso Haut / Bas est conservé : le pack s’ajoute à ton programme, il ne l’écrase pas.',
      'Pack « PPL 3 jours » adopté : 3 séances ajoutées à ton programme.',
      'Push · 12:34\n5 exercices · 3/15 séries faites\n\nLa séance sera enregistrée. Tu peux aussi annuler et continuer sans rien perdre.',
      'Jambes lourdes : évite si possible la veille de Bas 1 (mer) et Bas 2 (sam).',
      'Salle ou maison, 30 min à 1 h 30, PPL, split, upper/lower, full body… Filtre, ouvre un pack, lance une séance ou adopte la semaine complète.',
      'Aucun programme avec ces filtres. Touche TOUT pour réinitialiser.',
      'Confirmation demandée. Ton programme perso Haut / Bas est conservé, le pack s’ajoute aux jours indiqués.',
      'Échauffe-toi avec une série légère, sans aller à l’échec.',
      'Contrôle la phase excentrique, 2 secondes de descente.',
      'Note chaque série : c’est ce qui fait progresser tes charges.',
      'Dès que tu lances un repos, le chrono passe automatiquement en bulle flottante. En arrière-plan sur Android, il reste visible en notification avec compte à rebours. Autorise les notifications quand l\'app le demande.',
      'Repos proposé en premier (1:30 d\'origine)',
      'REPOS APRÈS LA SÉRIE', 'Sans repos', 'Défaut',
      'Choisir le repos après chaque série',
      'Repos terminé', 'À toi de jouer.', 'Repos en cours', 'Fin dans 1:30',
      '45 mouvements · silhouette et vidéo sur chaque fiche',
      'EXERCICES · 3 CHOISIS', '16 PROGRAMMES', 'DÉCEMBRE 2026 · 4 séances',
      '60 min · repos 90 s entre séries',
      'Ton programme Haut / Bas — 4 séances',
      'CHOISIS AU MOINS 1 EXERCICE',
      'MUSCLES CIBLÉS', 'DÉMONSTRATION', 'EXÉCUTION', 'ARRÊTER', 'REPOS',
      'VOIR LES SUGGESTIONS', 'SÉANCES', 'MINUTES',
      'Ex. Haut 3, Bras, Séance libre…',
      'COMMENCER', 'REPOS AUJOURD’HUI', 'Choisis une séance',
      'Ouvrir les réglages', 'Langue', 'Réglages',
      'Thème', 'THÈME', 'Système', 'Sombre', 'Clair',
      'Changer le jour', 'JOUR DE LA SÉANCE', 'JOUR DANS TON PROGRAMME',
      'Ce jour est déjà pris', 'Séance déjà dans ta semaine',
      'Échanger les jours', 'Les deux séances échangent leur jour',
      'Remplacer',
      'L’autre séance reste dans ton programme, sans jour fixe',
      'Déplacer', 'Elle quitte son jour actuel pour celui-ci',
      'Aussi ce jour', 'Elle aura lieu les deux jours',
      'Sans jour récurrent',
      'Séance créée à cette date, semaine type inchangée',
      'Ne rien changer', 'Retirer de la semaine type',
      'La séance et son historique sont conservés',
      'Retirée de la semaine type', 'Séance déplacée',
      'Placer une séance ce jour', 'Sans jour fixe',
      'DIMANCHE : jour libre', 'DIMANCHE : Bas 2', 'Haut 1 · MARDI',
      'Séance en cours', 'REPRENDRE LA SÉANCE', 'Réduire la séance',
      'Abandonner la séance', 'Abandonner la séance ?', 'ABANDONNER',
      'La séance en cours sera abandonnée sans être enregistrée.',
      'Nombre de répétitions', 'Diminuer les répétitions',
      'Augmenter les répétitions', 'Modifier les répétitions',
    ];
    for (final langue in ['en', 'es', 'de', 'it']) {
      Langue.code.value = langue;
      for (final src in sources) {
        final out = tr(src);
        expect(marqueurs.hasMatch(out), isFalse,
            reason:
                '[$langue] fragment français dans « $out » (source: « $src »)');
      }
    }
  });

  testWidgets('i18n parcours: programmes EN, réglages DE, suggestions IT',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(() => Langue.code.value = 'fr');
    Langue.code.value = 'en';
    await tester.pumpWidget(const MuscuApp());
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('ouvrir-programmes')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ouvrir-programmes')));
    await tester.pumpAndSettle();
    expect(find.text('FULL WEEKLY PACKS'), findsOneWidget);
    expect(find.textContaining('Push / Pull / Legs once a week'), findsWidgets);
    expect(find.textContaining('semaine'), findsNothing);
    await tester.tap(find.byKey(const Key('pack-ppl-3')));
    await tester.pumpAndSettle();
    expect(find.text('TYPICAL WEEK'), findsOneWidget);
    expect(find.text('ADOPT THIS PACK'), findsOneWidget);
    // Réglages en allemand
    Langue.code.value = 'de';
    await tester.pumpAndSettle();
    expect(find.text('DIESES PAKET ÜBERNEHMEN'), findsOneWidget);
  });

  testWidgets('motion: premier lancement langue -> accueil animé',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    addTearDown(() {
      Langue.premierLancement = false;
      Langue.code.value = 'fr';
    });
    Langue.premierLancement = true;
    Langue.code.value = 'fr';
    await tester.pumpWidget(const MuscuApp());
    // Entrées en cascade présentes dès la première frame.
    expect(find.byType(EntreeAnimee), findsWidgets);
    expect(find.text('Choisis ta langue'), findsOneWidget);
    // Discret : petites lignes sobres, aucun énorme bouton.
    expect(find.byType(OutlinedButton), findsNothing);
    expect(find.byType(FilledButton), findsNothing);
    expect(find.byType(ChoiceChip), findsNothing);
    for (final code in ['fr', 'en', 'es', 'de', 'it']) {
      final ligne = find.byKey(Key('premier-langue-$code'));
      expect(ligne, findsOneWidget, reason: code);
      final taille = tester.getSize(ligne);
      expect(taille.height, inInclusiveRange(48, 56), reason: code);
    }
    await tester.pump(const Duration(milliseconds: 900));
    await tester.tap(find.text('English'));
    await tester.pump(const Duration(milliseconds: 200));
    // Retour visuel de sélection avant bascule.
    expect(find.byIcon(Icons.check), findsWidgets);
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('NEW WORKOUT'), findsOneWidget);
  });

  testWidgets('motion réduite: accueil immédiat sans animation',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MediaQuery(
      data: MediaQueryData(disableAnimations: true),
      child: MuscuApp(),
    ));
    await tester.pump();
    final entrees = tester.widgetList<EntreeAnimee>(find.byType(EntreeAnimee));
    expect(entrees, isNotEmpty);
    expect(find.text('NOUVELLE SÉANCE'), findsOneWidget);
    // Aucune animation en cours : un seul pump suffit, rien à settle.
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('bulle timer: defile, sans soulignement, panneau vivant',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    addTearDown(() async => TimerRepos.arreter());
    await tester.pumpWidget(const MuscuApp());
    await tester.pumpAndSettle();
    await TimerRepos.lancer(90);
    await tester.pump();
    expect(find.text('1:30'), findsWidgets);
    final texte = tester.widget<Text>(find.text('1:30').last);
    expect(texte.style?.decoration, TextDecoration.none);
    TimerRepos.fin.value =
        DateTime.now().add(const Duration(seconds: 88));
    TimerRepos.tick.value++;
    await tester.pump();
    expect(find.text('1:28'), findsWidgets);
    await tester.tap(find.text('1:28').last);
    await tester.pumpAndSettle();
    expect(find.text('REPOS'), findsOneWidget);
    TimerRepos.fin.value =
        DateTime.now().add(const Duration(seconds: 86));
    TimerRepos.tick.value++;
    await tester.pump();
    expect(find.text('1:26'), findsWidgets);
    await TimerRepos.arreter();
    await tester.pump();
  });

  testWidgets('cocher série: choix repos preset puis bulle déplaçable',
      (tester) async {
    motionReduitePourTest(tester);
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(() async {
      await TimerRepos.arreter();
      ReglagesRepos.choixAvantLancement = true;
      ReglagesRepos.presets = [60, 120, 180];
      ReglagesRepos.positionBulle = null;
    });
    ReglagesRepos.choixAvantLancement = true;
    ReglagesRepos.presets = [30, 120, 180];
    await tester.pumpWidget(MuscuApp(maintenant: DateTime(2026, 12, 18)));
    // vendredi Haut 2, quel que soit le jour du test
    await tester.pumpAndSettle();
    // Lancer la séance du jour via le bouton central.
    await tester.tap(find.byKey(const Key('nav-commencer')));
    await tester.pumpAndSettle();
    // Cocher la première série (échauffement) : fenêtre de choix, pas de lancement direct.
    await tester.tap(find.byIcon(Icons.check).first);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('choix-repos-defaut')), findsOneWidget);
    expect(find.byKey(const Key('choix-repos-preset-0')), findsOneWidget);
    expect(find.byKey(const Key('choix-repos-perso')), findsOneWidget);
    expect(find.byKey(const Key('choix-repos-sans')), findsOneWidget);
    expect(TimerRepos.actif, isFalse);
    // Preset 0:30 -> bulle lancée.
    await tester.tap(find.byKey(const Key('choix-repos-preset-0')));
    await tester.pumpAndSettle();
    expect(TimerRepos.actif, isTrue);
    expect(find.byKey(const Key('bulle-repos')), findsOneWidget);
    final avant = tester.getTopLeft(find.byKey(const Key('bulle-repos')));
    final geste = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('bulle-repos'))));
    await geste.moveBy(const Offset(-260, -80));
    await tester.pump();
    await geste.moveBy(const Offset(-260, -80));
    await tester.pump();
    await geste.up();
    await tester.pumpAndSettle();
    final apres = tester.getTopLeft(find.byKey(const Key('bulle-repos')));
    expect(apres.dx, lessThan(avant.dx));
    expect(apres.dy, lessThan(avant.dy));
    // Snap bord gauche + position mémorisée.
    expect(apres.dx, 16);
    expect(ReglagesRepos.positionBulle, isNotNull);
    await TimerRepos.arreter();
    await tester.pump();
  });

  testWidgets('cocher série: sans repos ne lance rien', (tester) async {
    motionReduitePourTest(tester);
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(() async => TimerRepos.arreter());
    await tester.pumpWidget(MuscuApp(maintenant: DateTime(2026, 12, 18)));
    // vendredi Haut 2, quel que soit le jour du test
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('nav-commencer')));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.check).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('choix-repos-sans')));
    await tester.pumpAndSettle();
    expect(TimerRepos.actif, isFalse);
  });

  testWidgets('premier départ: vierge, aucun programme imposé', (tester) async {
    SharedPreferences.setMockInitialValues({});
    addTearDown(() => Depart.aFaire = false);
    Depart.aFaire = true;
    await tester.pumpWidget(const MuscuApp());
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('depart-zero')), findsOneWidget);
    expect(find.byKey(const Key('depart-pack')), findsOneWidget);
    expect(find.byKey(const Key('depart-import')), findsOneWidget);
    expect(find.text('Haut 1'), findsNothing);
    await tester.tap(find.byKey(const Key('depart-zero')));
    await tester.pumpAndSettle();
    expect(find.text('NOUVELLE SÉANCE'), findsOneWidget);
    await tester.scrollUntilVisible(
        find.text('Aucune séance pour le moment.'), 200);
    expect(find.text('Aucune séance pour le moment.'), findsOneWidget);
    final sp = await SharedPreferences.getInstance();
    expect(sp.getBool('depart_fait'), isTrue);
    expect(sp.getString('programme_mode'), 'vierge');
  });

  test('jours: appliquerJour déplace, échange, remplace, retire', () {
    final base = {2: 'Haut 1', 3: 'Bas 1', 5: 'Haut 2', 6: 'Bas 2'};
    // Déplacement vers un jour libre : source libérée.
    expect(
        appliquerJour(base, 'Bas 2', 7, const ChoixJour(ActionJour.assigner),
            jourSource: 6),
        {2: 'Haut 1', 3: 'Bas 1', 5: 'Haut 2', 7: 'Bas 2'});
    // Échange : aucune séance perdue.
    expect(
        appliquerJour(base, 'Bas 2', 5, const ChoixJour(ActionJour.echanger),
            jourSource: 6),
        {2: 'Haut 1', 3: 'Bas 1', 5: 'Bas 2', 6: 'Haut 2'});
    // Remplacer : l'occupant sort de la semaine type, rien d'autre.
    expect(
        appliquerJour(base, 'Bas 2', 5, const ChoixJour(ActionJour.remplacer),
            jourSource: 6),
        {2: 'Haut 1', 3: 'Bas 1', 5: 'Bas 2'});
    // Aucun : semaine inchangée. Retirer : source libérée.
    expect(appliquerJour(base, 'Nouvelle', 3, const ChoixJour(ActionJour.aucun)),
        base);
    expect(
        appliquerJour(base, 'Bas 2', 6, const ChoixJour(ActionJour.retirer),
            jourSource: 6),
        {2: 'Haut 1', 3: 'Bas 1', 5: 'Haut 2'});
    // Création d'un titre déjà planifié : déplacer vs aussi ce jour.
    expect(
        appliquerJour(base, 'Haut 1', 4,
            const ChoixJour(ActionJour.assigner, retirerAnciens: true)),
        {3: 'Bas 1', 4: 'Haut 1', 5: 'Haut 2', 6: 'Bas 2'});
    expect(
        appliquerJour(base, 'Haut 1', 4, const ChoixJour(ActionJour.assigner)),
        {2: 'Haut 1', 3: 'Bas 1', 4: 'Haut 1', 5: 'Haut 2', 6: 'Bas 2'});
  });

  testWidgets('jours: déplacer Bas 2 samedi -> dimanche au Calendrier',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MuscuApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('nav-Calendrier')));
    await tester.pumpAndSettle();
    expect(find.text('SEMAINE TYPE'), findsOneWidget);
    final samedi = find.byKey(const Key('semaine-jour-6'));
    await tester.ensureVisible(samedi);
    await tester.pumpAndSettle();
    await tester.tap(samedi);
    await tester.pumpAndSettle();
    expect(find.text('JOUR DE LA SÉANCE'), findsOneWidget);
    await tester.tap(find.byKey(const Key('changer-jour-7')));
    await tester.pumpAndSettle();
    expect(joursPreferes[7], 'Bas 2');
    expect(joursPreferes.containsKey(6), isFalse);
    expect(find.textContaining('Séance déplacée'), findsOneWidget);
    final sp = await SharedPreferences.getInstance();
    final brut = sp.getString('etat_v1') ?? '';
    expect(brut, contains('"7": "Bas 2"'));
    expect(brut, isNot(contains('"6": "Bas 2"')));
    // Accueil : libellé des jours dynamique, plus de MAR·MER·VEN·SAM figé.
    await tester.tap(find.byKey(const Key('nav-Accueil')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('TON PROGRAMME'), 200);
    expect(find.text('MAR · MER · VEN · DIM'), findsOneWidget);
  });

  testWidgets('jours: collision création = choix explicite, annuler garde le formulaire',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MuscuApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('NOUVELLE SÉANCE'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Bras collision');
    // Mercredi occupé par Bas 1.
    await tester.tap(find.byKey(const Key('jour-chip-3')));
    await tester.pumpAndSettle();
    expect(find.textContaining('MERCREDI : Bas 1'), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Développé assis machine').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('ENREGISTRER LA SÉANCE'));
    await tester.pumpAndSettle();
    expect(find.text('Ce jour est déjà pris'), findsOneWidget);
    // Annuler : retour au formulaire, rien créé, semaine inchangée.
    await tester.tap(find.byKey(const Key('jour-annuler')));
    await tester.pumpAndSettle();
    expect(find.text('ENREGISTRER LA SÉANCE'), findsOneWidget);
    expect(joursPreferes[3], 'Bas 1');
    // Réessayer puis remplacer : Bas 1 sort de la semaine type.
    await tester.tap(find.text('ENREGISTRER LA SÉANCE'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('jour-remplacer')));
    await tester.pumpAndSettle();
    expect(find.text('BRAS COLLISION'), findsOneWidget);
    expect(joursPreferes[3], 'Bras collision');
    expect(joursPreferes.values, isNot(contains('Bas 1')));
  });

  test('thème: résolution système/sombre/clair', () {
    expect(ThemeMuscu.clairEffectif(ThemeMode.dark, Brightness.light), isFalse);
    expect(ThemeMuscu.clairEffectif(ThemeMode.light, Brightness.dark), isTrue);
    expect(ThemeMuscu.clairEffectif(ThemeMode.system, Brightness.light), isTrue);
    expect(ThemeMuscu.clairEffectif(ThemeMode.system, Brightness.dark), isFalse);
  });

  testWidgets('thème: Clair dans Réglages, appliqué et persisté',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MuscuApp());
    await tester.pumpAndSettle();
    // Défaut sombre : apparence actuelle préservée.
    var app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
    expect(C.clair, isFalse);
    await tester.tap(find.byKey(const Key('ouvrir-reglages')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ligne-theme')), findsOneWidget);
    expect(find.text('Sombre'), findsOneWidget);
    await tester.tap(find.byKey(const Key('ligne-theme')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('theme-system')), findsOneWidget);
    expect(find.byKey(const Key('theme-dark')), findsOneWidget);
    await tester.tap(find.byKey(const Key('theme-light')));
    await tester.pumpAndSettle();
    app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.light);
    expect(C.clair, isTrue);
    expect(C.noir, const Color(0xFFFFFFFF)); // fond blanc
    expect(C.blanc, const Color(0xFF111111)); // texte noir
    expect(find.text('Clair'), findsOneWidget);
    final sp = await SharedPreferences.getInstance();
    expect(sp.getString('theme_mode'), 'light');
    // Rechargement simulé : le choix survit.
    ThemeMuscu.mode.value = ThemeMode.dark;
    await ThemeMuscu.charger();
    expect(ThemeMuscu.mode.value, ThemeMode.light);
  });

  testWidgets('thème: Système suit la luminosité du téléphone',
      (tester) async {
    SharedPreferences.setMockInitialValues({'theme_mode': 'system'});
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(
        () => tester.platformDispatcher.clearPlatformBrightnessTestValue());
    await ThemeMuscu.charger();
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpWidget(const MuscuApp());
    await tester.pumpAndSettle();
    expect(C.clair, isTrue);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expect(C.clair, isFalse);
    expect(find.text('Accueil'), findsOneWidget);
  });

  test('départ: existant conservé, frais détecté', () async {
    SharedPreferences.setMockInitialValues({'langue': 'fr'});
    await Depart.charger();
    expect(Depart.aFaire, isFalse);
    SharedPreferences.setMockInitialValues({});
    await Depart.charger();
    expect(Depart.aFaire, isTrue);
    Depart.aFaire = false;
  });

  testWidgets('reps: steppers et saisie directe, échauffement inclus',
      (tester) async {
    motionReduitePourTest(tester);
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
        home: Coquille(maintenant: DateTime(2026, 12, 18)))); // vendredi
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('nav-commencer')));
    await tester.pumpAndSettle();

    Finder reps(int ex, int serie) => find.descendant(
        of: find.byKey(Key('reps-valeur-$ex-$serie')),
        matching: find.byType(Text));
    // Échauffement (série 0) : 10 -> 11 -> 9 avec les steppers.
    expect(tester.widget<Text>(reps(0, 0)).data, '10');
    await tester.tap(find.byKey(const Key('reps-plus-0-0')));
    await tester.pump();
    expect(tester.widget<Text>(reps(0, 0)).data, '11');
    await tester.tap(find.byKey(const Key('reps-moins-0-0')));
    await tester.tap(find.byKey(const Key('reps-moins-0-0')));
    await tester.pump();
    expect(tester.widget<Text>(reps(0, 0)).data, '9');
    // Série normale : saisie directe au tap sur le chiffre.
    await tester.tap(find.byKey(const Key('reps-valeur-0-1')));
    await tester.pumpAndSettle();
    expect(find.text('Nombre de répétitions'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('champ-reps')), '14');
    await tester.tap(find.byKey(const Key('valider-reps')));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(reps(0, 1)).data, '14');
    // Laisser partir le dispose différé du contrôleur du dialogue.
    await tester.pump(const Duration(milliseconds: 450));
  });

  testWidgets(
      'séance en cours: onglets et réglages ne perdent ni état ni timer',
      (tester) async {
    motionReduitePourTest(tester);
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(() async => TimerRepos.arreter());
    await tester.pumpWidget(MaterialApp(
        home: Coquille(maintenant: DateTime(2026, 12, 18))));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('nav-commencer')));
    await tester.pumpAndSettle();
    expect(find.text('HAUT 2'), findsOneWidget);
    expectBoutonSeanceEnCours(tester);
    // Reps 10 -> 13 sur la première série normale, puis série cochée
    // et repos lancé : tout doit survivre à la navigation.
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byKey(const Key('reps-plus-0-1')));
      await tester.pump();
    }
    await tester.tap(find.byKey(const Key('serie-check-0-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('choix-repos-defaut')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(TimerRepos.actif, isTrue);
    final finRepos = TimerRepos.fin.value;

    for (final onglet in ['Exercices', 'Calendrier', 'Stats', 'Accueil']) {
      await tester.tap(find.byKey(Key('nav-$onglet')));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('REPRENDRE'), findsWidgets, reason: onglet);
      expectBoutonSeanceEnCours(tester);
      expect(TimerRepos.actif, isTrue, reason: onglet);
      expect(TimerRepos.fin.value, finRepos, reason: onglet);
    }
    // Réglages par-dessus la coquille, retour sans perte.
    expect(find.byKey(const Key('reprendre-seance')), findsOneWidget);
    await tester.tap(find.byKey(const Key('ouvrir-reglages')));
    await tester.pumpAndSettle();
    expect(find.text('RÉGLAGES'), findsOneWidget);
    await tester.tap(find.byKey(const Key('retour-reglages')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reprendre-seance')), findsOneWidget);

    await tester.tap(find.byKey(const Key('reprendre-seance')));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('HAUT 2'), findsOneWidget);
    final reps = find.descendant(
        of: find.byKey(const Key('reps-valeur-0-1')),
        matching: find.byType(Text));
    expect(tester.widget<Text>(reps).data, '13');
    expect(TimerRepos.fin.value, finRepos);

    // Fin explicite seulement : annuler garde la séance, confirmer
    // l'enregistre (reps + série faite persistées) et ferme la live.
    await tester.tap(find.text('TERMINER'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ANNULER'));
    await tester.pumpAndSettle();
    expect(find.text('HAUT 2'), findsOneWidget);
    await tester.tap(find.text('TERMINER'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('TERMINER ET ENREGISTRER'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reprendre-seance')), findsNothing);
    expect(find.text('COMMENCER'), findsOneWidget);
    expectBoutonRepos(tester);
    final sp = await SharedPreferences.getInstance();
    final etat = sp.getString('etat_v1') ?? '';
    expect(etat, contains('"reps": 13'));
    expect(etat, contains('"isCompleted": true'));
  });

  testWidgets('séance en cours: abandon explicite seulement',
      (tester) async {
    motionReduitePourTest(tester);
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(() async => TimerRepos.arreter());
    await tester.pumpWidget(MaterialApp(
        home: Coquille(maintenant: DateTime(2026, 12, 18))));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('nav-commencer')));
    await tester.pumpAndSettle();
    // Réduire vers l'Accueil ne ferme pas la séance.
    await tester.tap(find.byKey(const Key('minimiser-seance')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reprendre-seance')), findsOneWidget);
    await tester.tap(find.byKey(const Key('nav-commencer')));
    await tester.pumpAndSettle();
    expect(find.text('HAUT 2'), findsOneWidget);
    expectBoutonSeanceEnCours(tester);
    // Abandon : annuler garde, confirmer ferme sans enregistrer.
    await tester.tap(find.byKey(const Key('menu-seance')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('abandonner-seance')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ANNULER'));
    await tester.pumpAndSettle();
    expect(find.text('HAUT 2'), findsOneWidget);
    await tester.tap(find.byKey(const Key('menu-seance')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('abandonner-seance')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmer-abandon-seance')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reprendre-seance')), findsNothing);
    expect(find.text('COMMENCER'), findsOneWidget);
    expectBoutonRepos(tester);
  });

  testWidgets(
      'indicateur violet: pulse, navigation, retour volt après terminer',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // Animations réactivées pour ce seul test : pas de
    // pumpAndSettle tant que le point pulse.
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: false);
    await tester.pumpWidget(MaterialApp(
        home: Coquille(maintenant: DateTime(2026, 12, 18))));
    await tester.pump(const Duration(milliseconds: 600));
    expectBoutonRepos(tester);

    await tester.tap(find.byKey(const Key('nav-commencer')));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('HAUT 2'), findsOneWidget);
    expectBoutonSeanceEnCours(tester);

    double echellePoint() => tester
        .widget<Transform>(find.byKey(const Key('indicateur-seance-pulse')))
        .transform
        .storage[0];

    double opacitePoint() => tester
        .widget<Opacity>(find.byKey(const Key('indicateur-seance-opacite')))
        .opacity;
    final echelle1 = echellePoint();
    final opacite1 = opacitePoint();
    await tester.pump(const Duration(milliseconds: 300));
    expect(echellePoint(), isNot(closeTo(echelle1, .001)));
    expect(opacitePoint(), isNot(closeTo(opacite1, .001)));

    for (final onglet in ['Exercices', 'Calendrier', 'Stats', 'Accueil']) {
      await tester.tap(find.byKey(Key('nav-$onglet')));
      await tester.pump(const Duration(milliseconds: 350));
      expectBoutonSeanceEnCours(tester);
    }
    expect(find.byKey(const Key('reprendre-seance')), findsOneWidget);

    await tester.tap(find.byKey(const Key('nav-commencer')));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('TERMINER'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('TERMINER ET ENREGISTRER'));
    await tester.pump(const Duration(milliseconds: 600));
    expectBoutonRepos(tester);
    await tester.pumpAndSettle();
  });

  testWidgets('indicateur violet: statique en motion réduite, thème clair',
      (tester) async {
    motionReduitePourTest(tester);
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    C.clair = true;
    await tester.pumpWidget(MaterialApp(
        home: Coquille(maintenant: DateTime(2026, 12, 18))));
    await tester.pumpAndSettle();
    expectBoutonRepos(tester);
    await tester.tap(find.byKey(const Key('nav-commencer')));
    await tester.pumpAndSettle();
    expectBoutonSeanceEnCours(tester);
    // Libellé violet foncé sur fond clair (contraste), point statique :
    // aucun Transform/Opacity d'animation autour du point.
    final label =
        tester.widget<Text>(find.byKey(const Key('nav-commencer-label')));
    expect(label.style?.color, const Color(0xFF5B21B6));
    expect(find.byKey(const Key('indicateur-seance-pulse')), findsNothing);
    expect(find.byKey(const Key('indicateur-seance-opacite')), findsNothing);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
