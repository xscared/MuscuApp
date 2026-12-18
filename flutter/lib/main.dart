import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

void main() => runApp(const MuscuApp());

/// Design system MuscuApp — éditorial sportif.
/// Références (principes, aucun asset copié) : Nike Training Club
/// (photo plein cadre, typo massive), Apple Fitness+ (noir vrai,
/// un seul accent), Hevy/Strong (séance = instrument, tableau de
/// séries, chiffres tabulaires), Strava (progression visible).
/// Noir / blanc + volt. Pas de dégradé, pas d'illustration dessinée :
/// photos studio générées type catalogue fitness premium.
abstract final class C {
  static const noir = Color(0xFF0A0A0A);
  static const surface = Color(0xFF161616);
  static const ligne = Color(0xFF262626);
  static const blanc = Color(0xFFFFFFFF);
  static const gris = Color(0xFF9B9B9B);
  static const grisFonce = Color(0xFF5C5C5C);
  static const volt = Color(0xFFD4FF3F);
}

const _label = TextStyle(
  color: C.gris,
  fontSize: 11,
  fontWeight: FontWeight.w700,
  letterSpacing: 1.6,
);

class MuscuApp extends StatelessWidget {
  const MuscuApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MuscuApp',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: C.noir,
        colorScheme: const ColorScheme.dark(
          primary: C.volt,
          onPrimary: C.noir,
          surface: C.noir,
          onSurface: C.blanc,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: C.noir,
          foregroundColor: C.blanc,
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
        dividerTheme: const DividerThemeData(color: C.ligne, thickness: 1),
        navigationBarTheme: const NavigationBarThemeData(
          backgroundColor: C.noir,
          indicatorColor: Colors.transparent,
          labelTextStyle: WidgetStatePropertyAll(
            TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ),
      ),
      home: const Coquille(),
    );
  }
}

// ---------- Modèles (entités Room de la version Kotlin) ----------
class ExerciceDef {
  const ExerciceDef(this.nom, this.categorie, this.muscles, this.photo,
      {this.videoUrl});
  final String nom, categorie, muscles;

  /// Photo studio générée style catalogue premium (assets/exercices/).
  final String photo;
  final String? videoUrl;
}

const _p = 'assets/exercices';
const catalogue = <ExerciceDef>[
  ExerciceDef('Développé couché', 'Pectoraux', 'Pecs · Triceps · Épaules avant',
      '$_p/bench-press.jpg',
      videoUrl: 'assets/videos/bench-press.mp4'),
  ExerciceDef('Pompes', 'Pectoraux', 'Pecs · Triceps', 'assets/photos/planche-abdos.jpg'),
  ExerciceDef('Rowing barre', 'Dos', 'Dorsaux · Biceps', '$_p/deadlift.jpg'),
  ExerciceDef('Soulevé de terre', 'Dos', 'Chaîne postérieure',
      '$_p/deadlift.jpg'),
  ExerciceDef('Tirage poulie haute', 'Dos', 'Grand dorsal', '$_p/lat-pulldown.jpg'),
  ExerciceDef('Squat à la barre', 'Jambes', 'Quadriceps · Fessiers', '$_p/barbell-squat.jpg'),
  ExerciceDef('Presse à cuisses', 'Jambes', 'Quadriceps', '$_p/leg-press.jpg'),
  ExerciceDef('Fentes', 'Jambes', 'Quadriceps · Fessiers', '$_p/barbell-squat.jpg'),
  ExerciceDef('Développé militaire', 'Épaules', 'Deltoïdes',
      '$_p/overhead-press.jpg'),
  ExerciceDef('Élévations latérales', 'Épaules', 'Deltoïdes moyens',
      '$_p/dumbbell-curl.jpg'),
  ExerciceDef('Curls haltères', 'Bras', 'Biceps', '$_p/dumbbell-curl.jpg'),
  ExerciceDef('Extension triceps', 'Bras', 'Triceps', '$_p/lat-pulldown.jpg'),
  ExerciceDef('Crunchs', 'Abdos', 'Grand droit', 'assets/photos/planche-abdos.jpg'),
  ExerciceDef('Planche', 'Abdos', 'Gainage', 'assets/photos/planche-abdos.jpg'),
];

class Serie {
  Serie({this.reps = 10, this.poids = 20, this.echauffement = false});
  int reps;
  double poids;
  bool echauffement, faite = false;
}

class ExerciceSeance {
  ExerciceSeance(this.def)
      : series = [Serie(echauffement: true), Serie(), Serie(), Serie()];
  final ExerciceDef def;
  final List<Serie> series;
  bool favori = false;
}

class Seance {
  Seance(this.titre, this.date, this.exercices, {this.dureeMin = 55});
  final String titre;
  final DateTime date;
  final List<ExerciceSeance> exercices;
  final int dureeMin;
  double get volume => exercices.fold(
      0,
      (s, e) =>
          s +
          e.series
              .where((x) => x.faite && !x.echauffement)
              .fold(0.0, (a, x) => a + x.reps * x.poids));
}

// ---------- Coquille ----------
class Coquille extends StatefulWidget {
  const Coquille({super.key});
  @override
  State<Coquille> createState() => _CoquilleState();
}

class _CoquilleState extends State<Coquille> {
  int onglet = 0;
  final seances = <Seance>[
    Seance('Push Day', DateTime.now().subtract(const Duration(days: 2)), [
      ExerciceSeance(catalogue[0]),
      ExerciceSeance(catalogue[8]),
      ExerciceSeance(catalogue[11]),
    ], dureeMin: 58),
    Seance('Pull Day', DateTime.now().subtract(const Duration(days: 4)), [
      ExerciceSeance(catalogue[2]),
      ExerciceSeance(catalogue[4]),
      ExerciceSeance(catalogue[10]),
    ], dureeMin: 62),
    Seance('Leg Day', DateTime.now().subtract(const Duration(days: 6)), [
      ExerciceSeance(catalogue[5]),
      ExerciceSeance(catalogue[6]),
    ], dureeMin: 71),
  ];

  @override
  Widget build(BuildContext context) {
    final pages = [
      Accueil(seances: seances, onDemarrer: _demarrer),
      const Bibliotheque(),
      Calendrier(seances: seances),
      Stats(seances: seances),
    ];
    return Scaffold(
      body: SafeArea(bottom: false, child: pages[onglet]),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: C.ligne)),
        ),
        child: NavigationBar(
          selectedIndex: onglet,
          onDestinationSelected: (i) => setState(() => onglet = i),
          destinations: [
            _dest(Icons.home_outlined, Icons.home, 'Accueil', 0),
            _dest(Icons.list_alt_outlined, Icons.list_alt, 'Exercices', 1),
            _dest(Icons.calendar_today_outlined, Icons.calendar_today,
                'Calendrier', 2),
            _dest(Icons.bar_chart_outlined, Icons.bar_chart, 'Stats', 3),
          ],
        ),
      ),
    );
  }

  NavigationDestination _dest(
      IconData off, IconData on, String label, int i) {
    return NavigationDestination(
      icon: Icon(off, color: C.grisFonce),
      selectedIcon: Icon(on, color: C.volt),
      label: label,
    );
  }

  Future<void> _demarrer() async {
    final seance = Seance('Push Day', DateTime.now(), [
      ExerciceSeance(catalogue[0]),
      ExerciceSeance(catalogue[8]),
      ExerciceSeance(catalogue[11]),
    ]);
    final finie = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => SeanceLive(seance: seance)),
    );
    if (finie == true && mounted) setState(() => seances.insert(0, seance));
  }
}

// ---------- Accueil ----------
class Accueil extends StatelessWidget {
  const Accueil({super.key, required this.seances, required this.onDemarrer});
  final List<Seance> seances;
  final VoidCallback onDemarrer;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        // Barre supérieure sobre, façon Nike : wordmark + prénom.
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 18, 20, 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('MUSCU',
                  style: TextStyle(
                      color: C.blanc,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2)),
              Text('ARSENE', style: _label),
            ],
          ),
        ),
        // Hero photo plein cadre, titre massif par-dessus.
        Stack(
          children: [
            Image.asset('$_p/hero-studio.jpg',
                height: 420, width: double.infinity, fit: BoxFit.cover),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: .15),
                      Colors.black.withValues(alpha: .88),
                    ],
                    stops: const [.35, 1],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 20,
              right: 20,
              bottom: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('AUJOURD’HUI · PUSH', style: _label),
                  const SizedBox(height: 8),
                  const Text('PUSH\nDAY',
                      style: TextStyle(
                          color: C.blanc,
                          fontSize: 56,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1,
                          height: .95)),
                  const SizedBox(height: 10),
                  const Text('Pectoraux · Épaules · Triceps — 55 min',
                      style: TextStyle(color: Color(0xFFD8D8D8), fontSize: 14)),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: FilledButton(
                      onPressed: onDemarrer,
                      style: FilledButton.styleFrom(
                        backgroundColor: C.volt,
                        foregroundColor: C.noir,
                        shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.all(Radius.circular(4))),
                        textStyle: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            letterSpacing: .4),
                      ),
                      child: const Text('COMMENCER LA SÉANCE'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 28, 20, 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('HISTORIQUE', style: _label),
              Text('CETTE SEMAINE : 3 SÉANCES',
                  style: TextStyle(
                      color: C.volt,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.6)),
            ],
          ),
        ),
        for (final s in seances) _ligneHistorique(s),
        const SizedBox(height: 32),
      ],
    );
  }

  Widget _ligneHistorique(Seance s) {
    const mois = [
      'JANV', 'FÉVR', 'MARS', 'AVR', 'MAI', 'JUIN',
      'JUIL', 'AOÛT', 'SEPT', 'OCT', 'NOV', 'DÉC'
    ];
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: C.ligne)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${s.date.day}',
                    style: const TextStyle(
                        color: C.blanc,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        height: 1)),
                Text(mois[s.date.month - 1], style: _label),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.titre.toUpperCase(),
                    style: const TextStyle(
                        color: C.blanc,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .3)),
                const SizedBox(height: 3),
                Text(
                    '${s.exercices.length} exercices · ${s.dureeMin} min',
                    style: const TextStyle(color: C.gris, fontSize: 13)),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward, color: C.grisFonce, size: 18),
        ],
      ),
    );
  }
}

// ---------- Bibliothèque ----------
class Bibliotheque extends StatefulWidget {
  const Bibliotheque({super.key});
  @override
  State<Bibliotheque> createState() => _BibliothequeState();
}

class _BibliothequeState extends State<Bibliotheque> {
  String filtre = 'Tous';
  static const categories = [
    'Tous', 'Pectoraux', 'Dos', 'Jambes', 'Épaules', 'Bras', 'Abdos'
  ];

  @override
  Widget build(BuildContext context) {
    final liste =
        catalogue.where((e) => filtre == 'Tous' || e.categorie == filtre).toList();
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 22, 20, 4),
          child: Text('EXERCICES', style: TextStyle(
              color: C.blanc, fontSize: 32, fontWeight: FontWeight.w900,
              letterSpacing: -.5)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Text('${catalogue.length} mouvements · photo et vidéo sur chaque fiche',
              style: const TextStyle(color: C.gris, fontSize: 13)),
        ),
        // Filtres texte, soulignement volt — pas de chips bonbon.
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              for (final c in categories)
                GestureDetector(
                  onTap: () => setState(() => filtre = c),
                  child: Container(
                    margin: const EdgeInsets.only(right: 22),
                    padding: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: filtre == c ? C.volt : Colors.transparent,
                          width: 2,
                        ),
                      ),
                    ),
                    child: Text(c.toUpperCase(),
                        style: TextStyle(
                          color: filtre == c ? C.blanc : C.grisFonce,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          letterSpacing: .8,
                        )),
                  ),
                ),
            ],
          ),
        ),
        const Divider(height: 1),
        for (final e in liste)
          InkWell(
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => FicheExercice(def: e))),
            child: Container(
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: C.ligne)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Row(
                children: [
                  Image.asset(e.photo,
                      width: 72, height: 72, fit: BoxFit.cover),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.nom,
                            style: const TextStyle(
                                color: C.blanc,
                                fontSize: 16,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 3),
                        Text('${e.categorie} · ${e.muscles}',
                            style:
                                const TextStyle(color: C.gris, fontSize: 13)),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward, color: C.grisFonce, size: 18),
                ],
              ),
            ),
          ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class FicheExercice extends StatelessWidget {
  const FicheExercice({super.key, required this.def});
  final ExerciceDef def;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Stack(
            children: [
              Image.asset(def.photo,
                  height: 340, width: double.infinity, fit: BoxFit.cover),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: .35),
                        Colors.transparent,
                        Colors.black.withValues(alpha: .85),
                      ],
                      stops: const [0, .4, 1],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 8,
                left: 8,
                child: SafeArea(
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back, color: C.blanc),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ),
              Positioned(
                left: 20,
                right: 20,
                bottom: 18,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(def.categorie.toUpperCase(), style: _label),
                    const SizedBox(height: 6),
                    Text(def.nom.toUpperCase(),
                        style: const TextStyle(
                            color: C.blanc,
                            fontSize: 34,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -.5,
                            height: 1)),
                  ],
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('MUSCLES CIBLÉS', style: _label),
                const SizedBox(height: 6),
                Text(def.muscles,
                    style: const TextStyle(color: C.blanc, fontSize: 16)),
                const SizedBox(height: 28),
                const Text('DÉMONSTRATION', style: _label),
                const SizedBox(height: 10),
                // Vidéo du mouvement (assets/videos/, générée style catalogue) :
                // brancher video_player sur def.videoUrl pour la lecture.
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(def.photo, fit: BoxFit.cover),
                      ColoredBox(color: Colors.black.withValues(alpha: .45)),
                      const Center(
                        child: Icon(Icons.play_arrow,
                            color: C.volt, size: 56),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                const Text('EXÉCUTION', style: _label),
                const SizedBox(height: 12),
                _etape('01', 'Échauffe-toi avec une série légère, sans aller à l’échec.'),
                _etape('02', 'Contrôle la phase excentrique, 2 secondes de descente.'),
                _etape('03', 'Note chaque série : c’est ce qui fait progresser tes charges.'),
                const SizedBox(height: 36),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _etape(String n, String texte) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(n,
                style: const TextStyle(
                    color: C.volt,
                    fontSize: 15,
                    fontWeight: FontWeight.w800)),
            const SizedBox(width: 16),
            Expanded(
              child: Text(texte,
                  style: const TextStyle(
                      color: Color(0xFFD8D8D8), fontSize: 15, height: 1.45)),
            ),
          ],
        ),
      );
}

// ---------- Séance en direct : un instrument, pas une affiche ----------
class SeanceLive extends StatefulWidget {
  const SeanceLive({super.key, required this.seance});
  final Seance seance;
  @override
  State<SeanceLive> createState() => _SeanceLiveState();
}

class _SeanceLiveState extends State<SeanceLive> {
  Timer? _timer;
  DateTime? _finRepos; // horodatage : juste même en arrière-plan
  int reposTotal = 90;
  final _debut = DateTime.now();
  Timer? _chrono;

  int get reposRestant {
    if (_finRepos == null) return 0;
    return math.max(0, _finRepos!.difference(DateTime.now()).inSeconds);
  }

  String get _duree {
    final d = DateTime.now().difference(_debut);
    return '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
  }

  @override
  void initState() {
    super.initState();
    _chrono = Timer.periodic(
        const Duration(seconds: 1), (_) => mounted ? setState(() {}) : null);
  }

  void _lancerRepos(int secondes) {
    reposTotal = secondes;
    _finRepos = DateTime.now().add(Duration(seconds: secondes));
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (!mounted) return;
      setState(() {});
      if (reposRestant == 0) _timer?.cancel();
      // TODO mobile : notification + vibration (WorkoutTimerService Kotlin).
    });
    setState(() {});
  }

  @override
  void dispose() {
    _timer?.cancel();
    _chrono?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final restant = reposRestant;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.seance.titre.toUpperCase(),
            style: const TextStyle(
                fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: .5)),
        actions: [
          Center(
            child: Text(_duree,
                style: const TextStyle(
                    color: C.gris,
                    fontSize: 15,
                    fontFeatures: [FontFeature.tabularFigures()])),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('TERMINER',
                style: TextStyle(
                    color: C.volt,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .5)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 110),
        children: [
          for (final ex in widget.seance.exercices) _blocExercice(ex),
        ],
      ),
      // Timer de repos : barre pleine largeur, gros chiffres, lisible en salle.
      bottomSheet: restant > 0
          ? Container(
              color: C.volt,
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 22),
              child: Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('REPOS',
                          style: TextStyle(
                              color: C.noir,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.6)),
                      Text(
                          '${restant ~/ 60}:${(restant % 60).toString().padLeft(2, '0')}',
                          style: const TextStyle(
                              color: C.noir,
                              fontSize: 44,
                              fontWeight: FontWeight.w900,
                              height: 1,
                              fontFeatures: [FontFeature.tabularFigures()])),
                    ],
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () =>
                        _lancerRepos(reposRestant + 30),
                    child: const Text('+30 s',
                        style: TextStyle(
                            color: C.noir, fontWeight: FontWeight.w800)),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _finRepos = null),
                    child: const Text('PASSER',
                        style: TextStyle(
                            color: C.noir, fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
            )
          : null,
    );
  }

  Widget _blocExercice(ExerciceSeance ex) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 26, 20, 12),
          child: Row(
            children: [
              Expanded(
                child: Text(ex.def.nom,
                    style: const TextStyle(
                        color: C.blanc,
                        fontSize: 19,
                        fontWeight: FontWeight.w800)),
              ),
              IconButton(
                icon: Icon(
                    ex.favori ? Icons.star : Icons.star_border,
                    color: ex.favori ? C.volt : C.grisFonce,
                    size: 20),
                onPressed: () => setState(() => ex.favori = !ex.favori),
              ),
            ],
          ),
        ),
        // En-tête du tableau, façon Hevy/Strong.
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              SizedBox(width: 44, child: Text('SÉRIE', style: _label)),
              Expanded(child: Text('PRÉCÉDENT', style: _label)),
              SizedBox(width: 86, child: Text('KG', style: _label)),
              SizedBox(width: 52, child: Text('REPS', style: _label)),
              SizedBox(width: 40),
            ],
          ),
        ),
        const SizedBox(height: 6),
        for (var i = 0; i < ex.series.length; i++) _ligneSerie(ex, i),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
          child: TextButton(
            onPressed: () => setState(() => ex.series.add(Serie())),
            style: TextButton.styleFrom(
                foregroundColor: C.gris, padding: EdgeInsets.zero),
            child: const Text('+ AJOUTER UNE SÉRIE',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .8)),
          ),
        ),
      ],
    );
  }

  Widget _ligneSerie(ExerciceSeance ex, int i) {
    final s = ex.series[i];
    final num = s.echauffement ? 'É' : '${i}';
    return Container(
      color: s.faite ? C.surface : Colors.transparent,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            child: Text(num,
                style: TextStyle(
                    color: s.echauffement ? C.grisFonce : C.blanc,
                    fontSize: 16,
                    fontWeight: FontWeight.w700)),
          ),
          Expanded(
            child: Text(s.echauffement ? '—' : '60 × 10',
                style: const TextStyle(
                    color: C.grisFonce,
                    fontSize: 15,
                    fontFeatures: [FontFeature.tabularFigures()])),
          ),
          SizedBox(
            width: 86,
            child: Row(
              children: [
                _pas(Icons.remove, () =>
                    setState(() => s.poids = math.max(0, s.poids - 2.5))),
                Expanded(
                  child: Text(
                      s.poids.toStringAsFixed(s.poids % 1 == 0 ? 0 : 1),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: C.blanc,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          fontFeatures: [FontFeature.tabularFigures()])),
                ),
                _pas(Icons.add, () => setState(() => s.poids += 2.5)),
              ],
            ),
          ),
          SizedBox(
            width: 52,
            child: Text('${s.reps}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: C.blanc,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    fontFeatures: [FontFeature.tabularFigures()])),
          ),
          SizedBox(
            width: 40,
            child: GestureDetector(
              onTap: () {
                setState(() => s.faite = !s.faite);
                if (s.faite && !s.echauffement) _lancerRepos(90);
              },
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: s.faite ? C.volt : Colors.transparent,
                  border: Border.all(
                      color: s.faite ? C.volt : C.ligne, width: 1.5),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Icon(Icons.check,
                    size: 20, color: s.faite ? C.noir : C.grisFonce),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pas(IconData icone, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Icon(icone, color: C.grisFonce, size: 18),
      );
}

// ---------- Calendrier ----------
class Calendrier extends StatelessWidget {
  const Calendrier({super.key, required this.seances});
  final List<Seance> seances;
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    const mois = [
      'JANVIER', 'FÉVRIER', 'MARS', 'AVRIL', 'MAI', 'JUIN',
      'JUILLET', 'AOÛT', 'SEPTEMBRE', 'OCTOBRE', 'NOVEMBRE', 'DÉCEMBRE'
    ];
    final premier = DateTime(now.year, now.month, 1);
    final jours = DateTime(now.year, now.month + 1, 0).day;
    final decalage = premier.weekday - 1;
    final joursSeance = seances
        .where((s) => s.date.year == now.year && s.date.month == now.month)
        .map((s) => s.date.day)
        .toSet();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 32),
      children: [
        const Text('CALENDRIER',
            style: TextStyle(
                color: C.blanc,
                fontSize: 32,
                fontWeight: FontWeight.w900,
                letterSpacing: -.5)),
        const SizedBox(height: 4),
        Text('${mois[now.month - 1]} ${now.year} · ${joursSeance.length} séances',
            style: const TextStyle(color: C.gris, fontSize: 13)),
        const SizedBox(height: 26),
        Row(
          children: [
            for (final j in ['L', 'M', 'M', 'J', 'V', 'S', 'D'])
              Expanded(
                  child: Text(j,
                      textAlign: TextAlign.center, style: _label)),
          ],
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7, mainAxisSpacing: 4, crossAxisSpacing: 4),
          itemCount: decalage + jours,
          itemBuilder: (_, i) {
            if (i < decalage) return const SizedBox.shrink();
            final jour = i - decalage + 1;
            final actif = joursSeance.contains(jour);
            final aujourdhui = jour == now.day;
            return Container(
              decoration: BoxDecoration(
                color: actif ? C.volt : Colors.transparent,
                border: Border.all(
                    color: aujourdhui && !actif ? C.blanc : C.ligne),
                borderRadius: BorderRadius.circular(4),
              ),
              alignment: Alignment.center,
              child: Text('$jour',
                  style: TextStyle(
                      color: actif ? C.noir : C.blanc,
                      fontSize: 15,
                      fontWeight:
                          actif ? FontWeight.w800 : FontWeight.w500)),
            );
          },
        ),
      ],
    );
  }
}

// ---------- Stats ----------
class Stats extends StatelessWidget {
  const Stats({super.key, required this.seances});
  final List<Seance> seances;
  @override
  Widget build(BuildContext context) {
    final parCategorie = <String, int>{};
    for (final s in seances) {
      for (final e in s.exercices) {
        parCategorie[e.def.categorie] =
            (parCategorie[e.def.categorie] ?? 0) + 1;
      }
    }
    final maxV = parCategorie.values.fold(1, math.max);
    final minutes = seances.fold(0, (a, s) => a + s.dureeMin);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 32),
      children: [
        const Text('STATS',
            style: TextStyle(
                color: C.blanc,
                fontSize: 32,
                fontWeight: FontWeight.w900,
                letterSpacing: -.5)),
        const SizedBox(height: 26),
        Row(
          children: [
            _chiffre('${seances.length}', 'SÉANCES'),
            _chiffre('$minutes', 'MINUTES'),
            _chiffre(
                '${seances.fold(0, (a, s) => a + s.exercices.length)}',
                'EXERCICES'),
          ],
        ),
        const SizedBox(height: 36),
        const Text('RÉPARTITION MUSCULAIRE', style: _label),
        const SizedBox(height: 16),
        for (final e in parCategorie.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(e.key,
                        style: const TextStyle(
                            color: C.blanc,
                            fontSize: 14,
                            fontWeight: FontWeight.w600)),
                    Text('${e.value}',
                        style: const TextStyle(
                            color: C.gris,
                            fontFeatures: [FontFeature.tabularFigures()])),
                  ],
                ),
                const SizedBox(height: 7),
                LinearProgressIndicator(
                  value: e.value / maxV,
                  minHeight: 4,
                  color: C.volt,
                  backgroundColor: C.ligne,
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _chiffre(String valeur, String label) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(valeur,
                style: const TextStyle(
                    color: C.blanc,
                    fontSize: 40,
                    fontWeight: FontWeight.w900,
                    height: 1,
                    fontFeatures: [FontFeature.tabularFigures()])),
            const SizedBox(height: 6),
            Text(label, style: _label),
          ],
        ),
      );
}
