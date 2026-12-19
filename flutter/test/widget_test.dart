import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muscuapp/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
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
    SharedPreferences.setMockInitialValues({});
    addTearDown(() async {
      await TimerRepos.arreter();
      ReglagesRepos.choixAvantLancement = true;
      ReglagesRepos.presets = [60, 120, 180];
      ReglagesRepos.positionBulle = null;
    });
    ReglagesRepos.choixAvantLancement = true;
    ReglagesRepos.presets = [30, 120, 180];
    await tester.pumpWidget(const MuscuApp());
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
    SharedPreferences.setMockInitialValues({});
    addTearDown(() async => TimerRepos.arreter());
    await tester.pumpWidget(const MuscuApp());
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

  test('départ: existant conservé, frais détecté', () async {
    SharedPreferences.setMockInitialValues({'langue': 'fr'});
    await Depart.charger();
    expect(Depart.aFaire, isFalse);
    SharedPreferences.setMockInitialValues({});
    await Depart.charger();
    expect(Depart.aFaire, isTrue);
    Depart.aFaire = false;
  });
}
