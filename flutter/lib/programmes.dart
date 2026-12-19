part of 'main.dart';

// ---------- Bibliothèque de programmes (packs hebdomadaires) ----------
class SeancePack {
  const SeancePack(this.jour, this.seance);
  final int jour; // 1=lundi
  final SuggestionSeance seance;
}

class PackProgramme {
  const PackProgramme({
    required this.id,
    required this.titre,
    required this.lieu,
    required this.dureeMin,
    required this.type,
    required this.niveau,
    required this.description,
    required this.seances,
  });
  final String id, titre, lieu, type, niveau, description;
  final int dureeMin;
  final List<SeancePack> seances;
  int get jours => seances.length;
  ExerciceDef get imageDef => seances.first.seance.imageDef;
}

SuggestionSeance _s(String id, String titre, int duree, String niveau,
        String muscles, int repos, List<ExerciceSuggere> ex) =>
    SuggestionSeance(
        id: id,
        titre: titre,
        dureeMin: duree,
        niveau: niveau,
        muscles: muscles,
        reposSec: repos,
        exercices: ex);
ExerciceSuggere _e(String slug, int series, int reps,
        [String unite = 'reps']) =>
    ExerciceSuggere(slug, series, reps, unite: unite);

// Séances types réutilisées par les packs (catalogue 45 silhouettes).
final _push60 = _s('pack-push', 'Push', 60, 'Intermédiaire',
    'Pectoraux · Épaules · Triceps', 90, [
  _e('bench-press', 4, 8),
  _e('incline-bench-press', 3, 10),
  _e('seated-chest-press', 3, 12),
  _e('lateral-raise', 3, 14),
  _e('triceps-pushdown', 3, 12),
  _e('overhead-triceps-extension', 2, 12)
]);
final _pull60 = _s('pack-pull', 'Pull', 60, 'Intermédiaire',
    'Dos · Biceps · Arrière épaules', 90, [
  _e('lat-pulldown', 4, 10),
  _e('seated-cable-row', 3, 10),
  _e('one-arm-row', 3, 12),
  _e('rear-delt-fly', 3, 14),
  _e('barbell-curl', 3, 10),
  _e('cable-hammer-curl', 2, 12)
]);
final _legs60 = _s('pack-legs', 'Legs', 60, 'Intermédiaire',
    'Quadriceps · Ischios · Mollets', 120, [
  _e('barbell-squat', 4, 6),
  _e('leg-press', 3, 10),
  _e('leg-curl', 3, 12),
  _e('leg-extension', 3, 12),
  _e('calf-raise', 4, 15)
]);
final _upper60 = _s('pack-upper', 'Upper', 60, 'Intermédiaire',
    'Pecs · Dos · Épaules · Bras', 90, [
  _e('bench-press', 4, 8),
  _e('lat-pulldown', 4, 10),
  _e('dumbbell-shoulder-press', 3, 10),
  _e('machine-row', 3, 10),
  _e('dumbbell-curl', 2, 12),
  _e('triceps-pushdown', 2, 12)
]);
final _lower60 = _s('pack-lower', 'Lower', 60, 'Intermédiaire',
    'Jambes · Mollets · Abdos', 120, [
  _e('barbell-squat', 4, 6),
  _e('leg-press', 3, 10),
  _e('leg-curl', 3, 12),
  _e('lunge', 2, 10, 'reps/jambe'),
  _e('calf-raise', 3, 15),
  _e('cable-crunch', 3, 14)
]);
final _full45 =
    _s('pack-full45', 'Full body', 45, 'Débutant', 'Corps entier', 60, [
  _e('leg-press', 3, 10),
  _e('seated-chest-press', 3, 10),
  _e('seated-cable-row', 3, 10),
  _e('dumbbell-shoulder-press', 2, 10),
  _e('leg-curl', 2, 12),
  _e('plank', 3, 40, 's')
]);
final _full30 =
    _s('pack-full30', 'Full body express', 30, 'Débutant', 'Corps entier', 45, [
  _e('leg-press', 3, 10),
  _e('seated-chest-press', 3, 10),
  _e('seated-cable-row', 3, 10),
  _e('plank', 2, 40, 's')
]);
final _push30 = _s('pack-push30', 'Push express', 30, 'Tous niveaux',
    'Pecs · Épaules · Triceps', 45, [
  _e('seated-chest-press', 3, 10),
  _e('shoulder-press-machine', 3, 10),
  _e('lateral-raise', 2, 14),
  _e('triceps-pushdown', 2, 12)
]);
final _pull30 =
    _s('pack-pull30', 'Pull express', 30, 'Tous niveaux', 'Dos · Biceps', 45, [
  _e('lat-pulldown', 3, 10),
  _e('machine-row', 3, 10),
  _e('rear-delt-fly', 2, 14),
  _e('cable-curl', 2, 12)
]);
final _legs30 = _s(
    'pack-legs30', 'Legs express', 30, 'Tous niveaux', 'Jambes · Mollets', 60, [
  _e('leg-press', 3, 10),
  _e('leg-extension', 2, 12),
  _e('leg-curl', 2, 12),
  _e('calf-raise', 2, 15)
]);
final _pecs90 =
    _s('pack-pecs90', 'Pectoraux', 90, 'Avancé', 'Pecs · Triceps', 120, [
  _e('bench-press', 5, 6),
  _e('incline-bench-press', 4, 8),
  _e('dumbbell-bench-press', 3, 10),
  _e('pec-fly', 3, 12),
  _e('cable-fly', 3, 14),
  _e('dips', 3, 10),
  _e('triceps-pushdown', 3, 12)
]);
final _dos90 = _s('pack-dos90', 'Dos', 90, 'Avancé', 'Dos · Biceps', 120, [
  _e('deadlift', 4, 5),
  _e('pullup', 4, 8),
  _e('barbell-row', 4, 8),
  _e('lat-pulldown', 3, 10),
  _e('seated-cable-row', 3, 12),
  _e('shrug', 3, 12),
  _e('barbell-curl', 3, 10)
]);
final _jambes90 = _s('pack-jambes90', 'Jambes', 90, 'Avancé',
    'Quadriceps · Ischios · Mollets', 150, [
  _e('barbell-squat', 5, 5),
  _e('hack-squat', 4, 8),
  _e('leg-press', 3, 10),
  _e('leg-curl', 3, 12),
  _e('leg-extension', 3, 12),
  _e('lunge', 2, 10, 'reps/jambe'),
  _e('calf-raise', 4, 15)
]);
final _epaulesBras90 = _s('pack-epaules90', 'Épaules + bras', 90, 'Avancé',
    'Épaules · Biceps · Triceps', 90, [
  _e('overhead-press', 4, 6),
  _e('lateral-raise', 4, 14),
  _e('rear-delt-fly', 3, 14),
  _e('front-raise', 2, 12),
  _e('barbell-curl', 3, 10),
  _e('skull-crusher', 3, 10),
  _e('cable-hammer-curl', 2, 12)
]);
final _torse =
    _s('pack-torse', 'Torse', 60, 'Intermédiaire', 'Pecs · Dos · Épaules', 90, [
  _e('bench-press', 4, 8),
  _e('lat-pulldown', 4, 10),
  _e('incline-bench-press', 3, 10),
  _e('seated-cable-row', 3, 10),
  _e('lateral-raise', 3, 14)
]);
final _bras =
    _s('pack-bras', 'Bras', 45, 'Intermédiaire', 'Biceps · Triceps', 60, [
  _e('barbell-curl', 3, 10),
  _e('skull-crusher', 3, 10),
  _e('cable-hammer-curl', 3, 12),
  _e('triceps-pushdown', 3, 12),
  _e('dumbbell-curl', 2, 12),
  _e('overhead-triceps-extension', 2, 12)
]);
final _maisonFull = _s('pack-maison-full', 'Full body maison', 45,
    'Tous niveaux', 'Poids du corps', 45, [
  _e('pushup', 4, 15),
  _e('lunge', 3, 12, 'reps/jambe'),
  _e('dips', 3, 10),
  _e('calf-raise', 3, 20),
  _e('crunch', 3, 15),
  _e('plank', 3, 40, 's')
]);
final _maisonHaut = _s('pack-maison-haut', 'Haut maison', 30, 'Tous niveaux',
    'Pecs · Triceps · Abdos', 45, [
  _e('pushup', 4, 15),
  _e('dips', 3, 10),
  _e('crunch', 3, 15),
  _e('plank', 3, 40, 's')
]);
final _maisonBas = _s('pack-maison-bas', 'Bas maison', 30, 'Tous niveaux',
    'Jambes · Mollets · Gainage', 45, [
  _e('lunge', 4, 12, 'reps/jambe'),
  _e('calf-raise', 4, 20),
  _e('crunch', 3, 15),
  _e('plank', 3, 40, 's')
]);
final _halterUpper = _s('pack-halter-upper', 'Upper haltères', 45,
    'Tous niveaux', 'Haut du corps · Haltères', 60, [
  _e('dumbbell-bench-press', 3, 10),
  _e('one-arm-row', 3, 12),
  _e('dumbbell-shoulder-press', 3, 10),
  _e('lateral-raise', 2, 14),
  _e('dumbbell-curl', 2, 12)
]);
final _halterLower = _s('pack-halter-lower', 'Lower haltères', 45,
    'Tous niveaux', 'Jambes · Haltères', 60, [
  _e('lunge', 3, 10, 'reps/jambe'),
  _e('calf-raise', 3, 20),
  _e('crunch', 3, 15),
  _e('plank', 3, 40, 's')
]);
final _cardioAbdos = _s(
    'pack-cardio', 'Abdos + cardio', 30, 'Tous niveaux', 'Abdos · Cardio', 45, [
  _e('rowing-machine', 1, 10, 'min'),
  _e('cable-crunch', 3, 14),
  _e('hanging-leg-raise', 3, 12),
  _e('plank', 3, 40, 's')
]);

final packsProgrammes = <PackProgramme>[
  PackProgramme(
      id: 'ppl-3',
      titre: 'PPL 3 jours',
      lieu: 'Salle',
      dureeMin: 60,
      type: 'PPL',
      niveau: 'Intermédiaire',
      description: 'Push / Pull / Legs une fois par semaine.',
      seances: [
        SeancePack(1, _push60),
        SeancePack(3, _pull60),
        SeancePack(5, _legs60)
      ]),
  PackProgramme(
      id: 'ppl-6',
      titre: 'PPL 6 jours',
      lieu: 'Salle',
      dureeMin: 60,
      type: 'PPL',
      niveau: 'Avancé',
      description: 'Push / Pull / Legs deux fois par semaine.',
      seances: [
        SeancePack(1, _push60),
        SeancePack(2, _pull60),
        SeancePack(3, _legs60),
        SeancePack(4, _push60),
        SeancePack(5, _pull60),
        SeancePack(6, _legs60)
      ]),
  PackProgramme(
      id: 'upper-lower-4',
      titre: 'Upper / Lower 4 jours',
      lieu: 'Salle',
      dureeMin: 60,
      type: 'Upper/Lower',
      niveau: 'Intermédiaire',
      description: 'Haut et bas du corps, deux fois chacun.',
      seances: [
        SeancePack(1, _upper60),
        SeancePack(2, _lower60),
        SeancePack(4, _upper60),
        SeancePack(5, _lower60)
      ]),
  PackProgramme(
      id: 'full-3',
      titre: 'Full body 3 jours',
      lieu: 'Salle',
      dureeMin: 45,
      type: 'Full body',
      niveau: 'Débutant',
      description: 'Corps entier trois fois, séances de 45 min.',
      seances: [
        SeancePack(1, _full45),
        SeancePack(3, _full45),
        SeancePack(5, _full45)
      ]),
  PackProgramme(
      id: 'full-2',
      titre: 'Full body 2 jours',
      lieu: 'Salle',
      dureeMin: 60,
      type: 'Full body',
      niveau: 'Débutant',
      description: 'Deux grosses séances corps entier par semaine.',
      seances: [SeancePack(2, _full45), SeancePack(5, _full45)]),
  PackProgramme(
      id: 'split-4',
      titre: 'Split 4 jours',
      lieu: 'Salle',
      dureeMin: 60,
      type: 'Split',
      niveau: 'Intermédiaire',
      description: 'Pecs/triceps, dos/biceps, jambes, épaules/bras.',
      seances: [
        SeancePack(1, _push60),
        SeancePack(2, _pull60),
        SeancePack(4, _legs60),
        SeancePack(5, _bras)
      ]),
  PackProgramme(
      id: 'split-5',
      titre: 'Split 5 jours',
      lieu: 'Salle',
      dureeMin: 60,
      type: 'Split',
      niveau: 'Avancé',
      description: 'Un groupe musculaire par jour, cinq jours.',
      seances: [
        SeancePack(1, _pecs90),
        SeancePack(2, _dos90),
        SeancePack(3, _jambes90),
        SeancePack(4, _epaulesBras90),
        SeancePack(5, _cardioAbdos)
      ]),
  PackProgramme(
      id: 'arnold-6',
      titre: 'Arnold split 6 jours',
      lieu: 'Salle',
      dureeMin: 60,
      type: 'Arnold',
      niveau: 'Avancé',
      description: 'Torse / bras / jambes, deux fois par semaine.',
      seances: [
        SeancePack(1, _torse),
        SeancePack(2, _bras),
        SeancePack(3, _legs60),
        SeancePack(4, _torse),
        SeancePack(5, _bras),
        SeancePack(6, _legs60)
      ]),
  PackProgramme(
      id: 'torse-bras-4',
      titre: 'Torse / Bras 4 jours',
      lieu: 'Salle',
      dureeMin: 60,
      type: 'Torse/Bras',
      niveau: 'Intermédiaire',
      description: 'Torse et bras alternés avec les jambes.',
      seances: [
        SeancePack(1, _torse),
        SeancePack(2, _legs60),
        SeancePack(4, _bras),
        SeancePack(5, _torse)
      ]),
  PackProgramme(
      id: 'express-30-4',
      titre: 'Express 30 min · 4 jours',
      lieu: 'Salle',
      dureeMin: 30,
      type: 'PPL',
      niveau: 'Tous niveaux',
      description: 'Séances courtes de 30 min, quatre fois par semaine.',
      seances: [
        SeancePack(1, _push30),
        SeancePack(2, _pull30),
        SeancePack(4, _legs30),
        SeancePack(5, _cardioAbdos)
      ]),
  PackProgramme(
      id: 'long-90-4',
      titre: 'Long 1 h 30 · 4 jours',
      lieu: 'Salle',
      dureeMin: 90,
      type: 'Split',
      niveau: 'Avancé',
      description: 'Gros volume, séances longues de 1 h 30.',
      seances: [
        SeancePack(1, _pecs90),
        SeancePack(2, _dos90),
        SeancePack(4, _jambes90),
        SeancePack(5, _epaulesBras90)
      ]),
  PackProgramme(
      id: 'maison-3',
      titre: 'Maison sans matériel · 3 jours',
      lieu: 'Maison',
      dureeMin: 45,
      type: 'Full body',
      niveau: 'Tous niveaux',
      description: 'Poids du corps, aucun matériel.',
      seances: [
        SeancePack(1, _maisonFull),
        SeancePack(3, _maisonHaut),
        SeancePack(5, _maisonBas)
      ]),
  PackProgramme(
      id: 'maison-30-4',
      titre: 'Maison express 30 min · 4 jours',
      lieu: 'Maison',
      dureeMin: 30,
      type: 'Upper/Lower',
      niveau: 'Tous niveaux',
      description: 'Haut/bas à la maison en 30 min.',
      seances: [
        SeancePack(1, _maisonHaut),
        SeancePack(2, _maisonBas),
        SeancePack(4, _maisonHaut),
        SeancePack(5, _maisonBas)
      ]),
  PackProgramme(
      id: 'maison-halteres-4',
      titre: 'Maison haltères · 4 jours',
      lieu: 'Maison',
      dureeMin: 45,
      type: 'Upper/Lower',
      niveau: 'Tous niveaux',
      description: 'Une paire d’haltères suffit.',
      seances: [
        SeancePack(1, _halterUpper),
        SeancePack(2, _halterLower),
        SeancePack(4, _halterUpper),
        SeancePack(5, _halterLower)
      ]),
  PackProgramme(
      id: 'maison-ppl-3',
      titre: 'PPL maison haltères · 3 jours',
      lieu: 'Maison',
      dureeMin: 45,
      type: 'PPL',
      niveau: 'Intermédiaire',
      description: 'Push/pull/legs à la maison avec haltères.',
      seances: [
        SeancePack(1, _halterUpper),
        SeancePack(3, _maisonHaut),
        SeancePack(5, _halterLower)
      ]),
  PackProgramme(
      id: 'debutant-salle-3',
      titre: 'Débutant salle · 3 jours',
      lieu: 'Salle',
      dureeMin: 45,
      type: 'Full body',
      niveau: 'Débutant',
      description: 'Machines guidées pour démarrer en salle.',
      seances: [
        SeancePack(1, _full45),
        SeancePack(3, _full30),
        SeancePack(5, _full45)
      ]),
];

// ---------- Bibliothèque de programmes ----------
class ProgrammesPage extends StatefulWidget {
  const ProgrammesPage(
      {super.key,
      required this.onLancer,
      required this.onAjouter,
      required this.onAdopter});
  final void Function(SuggestionSeance) onLancer;
  final void Function(SuggestionSeance) onAjouter;
  final void Function(PackProgramme) onAdopter;
  @override
  State<ProgrammesPage> createState() => _ProgrammesPageState();
}

class _ProgrammesPageState extends State<ProgrammesPage> {
  String? lieu;
  int? duree;
  int? jours;
  String? type;
  String? niveau;

  List<PackProgramme> get filtres => [
        for (final pack in packsProgrammes)
          if ((lieu == null || pack.lieu == lieu) &&
              (duree == null || pack.dureeMin == duree) &&
              (jours == null || pack.jours == jours) &&
              (type == null || pack.type == type) &&
              (niveau == null || pack.niveau == niveau))
            pack
      ];

  Widget _chips<T>(String titre, List<(String, T?)> options, T? valeur,
      void Function(T?) onChoix) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Text(tr(titre), style: _label)),
      SizedBox(
        height: 40,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          children: [
            for (final (label, v) in options)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  key: Key('filtre-$titre-$label'),
                  label: Text(tr(label)),
                  selected: valeur == v,
                  onSelected: (_) => setState(() => onChoix(v)),
                  backgroundColor: C.surface,
                  selectedColor: C.volt,
                  labelStyle: TextStyle(
                      color: valeur == v ? C.noirSurVolt : C.blanc,
                      fontWeight: FontWeight.w800,
                      fontSize: 13),
                  side: BorderSide(color: C.ligne),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4)),
                ),
              ),
          ],
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    PaletteMuscu.of(context);
    final liste = filtres;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('PROGRAMMES'),
            style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: .5)),
        actions: [
          TextButton(
            onPressed: () => setState(() {
              lieu = null;
              duree = null;
              jours = null;
              type = null;
              niveau = null;
            }),
            child: Text(tr('TOUT'),
                style: TextStyle(color: C.voltTexte, fontWeight: FontWeight.w900)),
          ),
        ],
      ),
      body: ListView(children: [
        Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Text(tr('PACKS COMPLETS HEBDOMADAIRES'),
              style: TextStyle(
                  color: C.blanc, fontSize: 24, fontWeight: FontWeight.w900)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
          child: Text(
              tr('Salle ou maison, 30 min à 1 h 30, PPL, split, upper/lower, '
                  'full body… Filtre, ouvre un pack, lance une séance ou '
                  'adopte la semaine complète.'),
              style: TextStyle(color: C.gris, fontSize: 14, height: 1.45)),
        ),
        _chips<String>(
            'LIEU',
            [('Tous', null), ('Salle', 'Salle'), ('Maison', 'Maison')],
            lieu,
            (v) => lieu = v),
        _chips<int>(
            'DURÉE PAR SÉANCE',
            [
              ('Toutes', null),
              ('30 min', 30),
              ('45 min', 45),
              ('1 h', 60),
              ('1 h 30', 90)
            ],
            duree,
            (v) => duree = v),
        _chips<int>(
            'JOURS / SEMAINE',
            [
              ('Tous', null),
              ('2 j', 2),
              ('3 j', 3),
              ('4 j', 4),
              ('5 j', 5),
              ('6 j', 6)
            ],
            jours,
            (v) => jours = v),
        _chips<String>(
            'TYPE',
            [
              ('Tous', null),
              ('PPL', 'PPL'),
              ('Upper/Lower', 'Upper/Lower'),
              ('Full body', 'Full body'),
              ('Split', 'Split'),
              ('Arnold', 'Arnold'),
              ('Torse/Bras', 'Torse/Bras')
            ],
            type,
            (v) => type = v),
        _chips<String>(
            'NIVEAU',
            [
              ('Tous', null),
              ('Débutant', 'Débutant'),
              ('Intermédiaire', 'Intermédiaire'),
              ('Avancé', 'Avancé'),
              ('Tous niveaux', 'Tous niveaux')
            ],
            niveau,
            (v) => niveau = v),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
          child: Text(
              tr('${liste.length} PROGRAMME${liste.length > 1 ? 'S' : ''}'),
              style: _label),
        ),
        if (liste.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            child: Text(
                tr('Aucun programme avec ces filtres. '
                    'Touche TOUT pour réinitialiser.'),
                style: TextStyle(color: C.gris, fontSize: 14, height: 1.45)),
          ),
        for (var i = 0; i < liste.length; i++)
          EntreeAnimee(
            key: ValueKey('pack-anim-${liste[i].id}'),
            delaiMs: (i > 5 ? 5 : i) * 60,
            dy: 18,
            child: _CartePack(
              pack: liste[i],
              onTap: () => Navigator.push(
                context,
                RouteMuscu(
                    builder: (_) => DetailPack(
                          pack: liste[i],
                          onLancer: widget.onLancer,
                          onAjouter: widget.onAjouter,
                          onAdopter: widget.onAdopter,
                        )),
              ),
            ),
          ),
        const SizedBox(height: 28),
      ]),
    );
  }
}

class _CartePack extends StatelessWidget {
  const _CartePack({required this.pack, required this.onTap});
  final PackProgramme pack;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    PaletteMuscu.of(context);
    return InkWell(
      key: Key('pack-${pack.id}'),
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: C.surface,
          border: Border.all(color: C.ligne),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Image.asset(pack.imageDef.photo,
              width: 76, height: 76, fit: BoxFit.cover),
          const SizedBox(width: 14),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr(pack.titre).toUpperCase(),
                  style: TextStyle(
                      color: C.blanc,
                      fontSize: 17,
                      fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text(
                  '${tr(pack.lieu).toUpperCase()} · ${pack.jours} ${tr('J/SEM')} · '
                  '${pack.dureeMin >= 60 ? '${pack.dureeMin ~/ 60} H${pack.dureeMin % 60 == 0 ? '' : ' ${pack.dureeMin % 60}'}' : '${pack.dureeMin} MIN'} · '
                  '${tr(pack.type).toUpperCase()}',
                  style: TextStyle(
                      color: C.voltTexte,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: .8)),
              const SizedBox(height: 5),
              Text(
                  '${tr(pack.description)} ${tr('Niveau :')} ${tr(pack.niveau)}.',
                  style: TextStyle(
                      color: C.gris, fontSize: 13, height: 1.4)),
            ]),
          ),
          Icon(Icons.chevron_right, color: C.voltTexte),
        ]),
      ),
    );
  }
}

class DetailPack extends StatelessWidget {
  const DetailPack(
      {super.key,
      required this.pack,
      required this.onLancer,
      required this.onAjouter,
      required this.onAdopter});
  final PackProgramme pack;
  final void Function(SuggestionSeance) onLancer;
  final void Function(SuggestionSeance) onAjouter;
  final void Function(PackProgramme) onAdopter;

  @override
  Widget build(BuildContext context) {
    PaletteMuscu.of(context);
    const jours = [
      'LUNDI',
      'MARDI',
      'MERCREDI',
      'JEUDI',
      'VENDREDI',
      'SAMEDI',
      'DIMANCHE'
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(pack.titre).toUpperCase(),
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          Image.asset(pack.imageDef.photo,
              height: 210, width: double.infinity, fit: BoxFit.cover),
          const SizedBox(height: 16),
          Text(
              '${tr(pack.lieu).toUpperCase()} · ${pack.jours} ${tr('JOURS/SEM')} · '
              '${pack.dureeMin} ${tr('MIN/SÉANCE')} · ${tr(pack.type).toUpperCase()} · '
              '${tr(pack.niveau).toUpperCase()}',
              style: TextStyle(
                  color: C.voltTexte,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .8)),
          const SizedBox(height: 8),
          Text(tr(pack.description),
              style:
                  TextStyle(color: C.gris, fontSize: 15, height: 1.45)),
          const SizedBox(height: 18),
          SizedBox(
            height: 54,
            child: FilledButton(
              key: Key('pack-adopter-${pack.id}'),
              onPressed: () => onAdopter(pack),
              style: FilledButton.styleFrom(
                backgroundColor: C.volt,
                foregroundColor: C.noirSurVolt,
                shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(4))),
                textStyle:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
              ),
              child: Text(tr('ADOPTER CE PACK')),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
                tr('Confirmation demandée. Ton programme perso Haut / Bas '
                    'est conservé, le pack s’ajoute aux jours indiqués.'),
                style: TextStyle(color: C.gris, fontSize: 12, height: 1.4)),
          ),
          const SizedBox(height: 24),
          Text(tr('SEMAINE TYPE'), style: _label),
          for (var jour = 1; jour <= 7; jour++) ...[
            const SizedBox(height: 14),
            Text(tr(jours[jour - 1]),
                style: TextStyle(
                    color: C.blanc,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1)),
            if (pack.seances.where((x) => x.jour == jour).isEmpty)
              Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text(tr('Repos'),
                    style: TextStyle(color: C.grisFonce, fontSize: 14)),
              ),
            for (final sp in pack.seances.where((x) => x.jour == jour))
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: C.surface,
                  border: Border.all(color: C.ligne),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Image.asset(sp.seance.imageDef.photo,
                            width: 58, height: 58, fit: BoxFit.cover),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(tr(sp.seance.titre).toUpperCase(),
                                    style: TextStyle(
                                        color: C.blanc,
                                        fontSize: 17,
                                        fontWeight: FontWeight.w900)),
                                Text(
                                    tr('${sp.seance.dureeMin} min · repos '
                                        '${sp.seance.reposSec} s entre séries'),
                                    style: TextStyle(
                                        color: C.voltTexte,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700)),
                                Text(tr(sp.seance.muscles),
                                    style: TextStyle(
                                        color: C.gris, fontSize: 13)),
                              ]),
                        ),
                      ]),
                      const SizedBox(height: 10),
                      for (final e in sp.seance.exercices)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(children: [
                            Expanded(
                                child: Text(tr(parSlug(e.slug).nom),
                                    style: TextStyle(
                                        color: C.blanc, fontSize: 14))),
                            Text(e.prescription,
                                style: TextStyle(
                                    color: C.voltTexte,
                                    fontWeight: FontWeight.w800)),
                          ]),
                        ),
                      const SizedBox(height: 10),
                      Row(children: [
                        Expanded(
                          child: SizedBox(
                            height: 46,
                            child: FilledButton(
                              key: Key(
                                  'pack-lancer-${pack.id}-${sp.jour}-${sp.seance.id}'),
                              onPressed: () => onLancer(sp.seance),
                              style: FilledButton.styleFrom(
                                backgroundColor: C.volt,
                                foregroundColor: C.noirSurVolt,
                                shape: const RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.all(Radius.circular(4))),
                                textStyle: const TextStyle(
                                    fontWeight: FontWeight.w900),
                              ),
                              child: Text(tr('LANCER')),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: SizedBox(
                            height: 46,
                            child: OutlinedButton(
                              onPressed: () => onAjouter(sp.seance),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: C.blanc,
                                side: BorderSide(color: C.ligne),
                                shape: const RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.all(Radius.circular(4))),
                                textStyle: const TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.w800),
                              ),
                              child: Text(tr('AJOUTER CETTE SÉANCE'),
                                  textAlign: TextAlign.center),
                            ),
                          ),
                        ),
                      ]),
                    ]),
              ),
          ],
        ],
      ),
    );
  }
}
