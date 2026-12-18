import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

void main() => runApp(const MuscuApp());

/// Nouveau thème : fond clair crème, indigo profond + menthe.
/// (Remplace l'ancien thème noir/orange de la version Kotlin.)
abstract final class Palette {
  static const fond = Color(0xFFF5F6FA);
  static const carte = Colors.white;
  static const encre = Color(0xFF171A2E);
  static const gris = Color(0xFF6B7086);
  static const indigo = Color(0xFF4F46E5);
  static const violet = Color(0xFF7C3AED);
  static const menthe = Color(0xFF0DBD8B);
  static const corail = Color(0xFFFF6B6B);
  static const soleil = Color(0xFFFFB020);
}

class MuscuApp extends StatelessWidget {
  const MuscuApp({super.key});
  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: Palette.indigo,
      brightness: Brightness.light,
    ).copyWith(surface: Palette.fond, primary: Palette.indigo);
    return MaterialApp(
      title: 'MuscuApp',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: scheme,
        scaffoldBackgroundColor: Palette.fond,
        cardTheme: CardThemeData(
          color: Palette.carte,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFFE7E9F2)),
          ),
        ),
        chipTheme: ChipThemeData(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        ),
      ),
      home: const Coquille(),
    );
  }
}

// ---------- Modèles (repris des entités Room de la version Kotlin) ----------
enum TypeMachine { banc, barre, halteres, poulie, presse, poidsCorps }

class ExerciceDef {
  const ExerciceDef(this.nom, this.categorie, this.machine, this.muscles,
      {this.videoUrl});
  final String nom, categorie, muscles;
  final TypeMachine machine;

  /// Emplacement prévu pour la vidéo de démonstration (à brancher).
  final String? videoUrl;
}

const catalogue = <ExerciceDef>[
  ExerciceDef('Développé couché', 'Pectoraux', TypeMachine.banc, 'Pecs · Triceps · Épaules avant'),
  ExerciceDef('Pompes', 'Pectoraux', TypeMachine.poidsCorps, 'Pecs · Triceps'),
  ExerciceDef('Rowing barre', 'Dos', TypeMachine.barre, 'Dorsaux · Biceps'),
  ExerciceDef('Soulevé de terre', 'Dos', TypeMachine.barre, 'Chaîne postérieure'),
  ExerciceDef('Tirage poulie haute', 'Dos', TypeMachine.poulie, 'Grand dorsal'),
  ExerciceDef('Squat à la barre', 'Jambes', TypeMachine.barre, 'Quadriceps · Fessiers'),
  ExerciceDef('Presse à cuisses', 'Jambes', TypeMachine.presse, 'Quadriceps'),
  ExerciceDef('Fentes', 'Jambes', TypeMachine.halteres, 'Quadriceps · Fessiers'),
  ExerciceDef('Développé militaire', 'Épaules', TypeMachine.barre, 'Deltoïdes'),
  ExerciceDef('Élévations latérales', 'Épaules', TypeMachine.halteres, 'Deltoïdes moyens'),
  ExerciceDef('Curls haltères', 'Bras', TypeMachine.halteres, 'Biceps'),
  ExerciceDef('Extension triceps', 'Bras', TypeMachine.poulie, 'Triceps'),
  ExerciceDef('Crunchs', 'Abdos', TypeMachine.poidsCorps, 'Grand droit'),
  ExerciceDef('Planche', 'Abdos', TypeMachine.poidsCorps, 'Gainage'),
];

class Serie {
  Serie({this.reps = 10, this.poids = 20, this.echauffement = false});
  int reps;
  double poids;
  bool echauffement, faite = false;
}

class ExerciceSeance {
  ExerciceSeance(this.def) : series = [Serie(echauffement: true), Serie(), Serie(), Serie()];
  final ExerciceDef def;
  final List<Serie> series;
  bool favori = false;
}

class Seance {
  Seance(this.titre, this.date, this.exercices);
  final String titre;
  final DateTime date;
  final List<ExerciceSeance> exercices;
  double get volume => exercices.fold(
      0,
      (s, e) =>
          s +
          e.series
              .where((x) => x.faite && !x.echauffement)
              .fold(0.0, (a, x) => a + x.reps * x.poids));
}

// ---------- Coquille + navigation ----------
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
    ]),
    Seance('Pull Day', DateTime.now().subtract(const Duration(days: 4)), [
      ExerciceSeance(catalogue[2]),
      ExerciceSeance(catalogue[4]),
      ExerciceSeance(catalogue[10]),
    ]),
    Seance('Leg Day', DateTime.now().subtract(const Duration(days: 6)), [
      ExerciceSeance(catalogue[5]),
      ExerciceSeance(catalogue[6]),
    ]),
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
      body: SafeArea(child: pages[onglet]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: onglet,
        onDestinationSelected: (i) => setState(() => onglet = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_rounded), label: 'Accueil'),
          NavigationDestination(icon: Icon(Icons.fitness_center_rounded), label: 'Exercices'),
          NavigationDestination(icon: Icon(Icons.calendar_month_rounded), label: 'Calendrier'),
          NavigationDestination(icon: Icon(Icons.bar_chart_rounded), label: 'Stats'),
        ],
      ),
    );
  }

  Future<void> _demarrer() async {
    final seance = Seance('Séance du jour', DateTime.now(), [
      ExerciceSeance(catalogue[0]),
      ExerciceSeance(catalogue[2]),
      ExerciceSeance(catalogue[5]),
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
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        const Text('Salut Arsene', style: TextStyle(fontSize: 15, color: Palette.gris)),
        const Text('Prêt à pousser ?', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Palette.encre)),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: const LinearGradient(colors: [Palette.indigo, Palette.violet]),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('SUGGESTION DU JOUR', style: TextStyle(color: Colors.white70, fontSize: 12, letterSpacing: 1.4)),
            const SizedBox(height: 6),
            const Text('Push Day', style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
            const Text('Pectoraux · Épaules · Triceps — environ 55 min',
                style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onDemarrer,
              style: FilledButton.styleFrom(backgroundColor: Palette.menthe, foregroundColor: Colors.white),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Démarrer l’entraînement'),
            ),
          ]),
        ),
        const SizedBox(height: 24),
        const Text('Mes séances', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        for (final s in seances)
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              leading: CircleAvatar(
                backgroundColor: Palette.indigo.withValues(alpha: .12),
                child: const Icon(Icons.fitness_center_rounded, color: Palette.indigo),
              ),
              title: Text(s.titre, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('${s.exercices.length} exercices · ${_dateFr(s.date)}'),
              trailing: const Icon(Icons.chevron_right_rounded),
            ),
          ),
      ],
    );
  }
}

String _dateFr(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

// ---------- Bibliothèque d'exercices ----------
class Bibliotheque extends StatefulWidget {
  const Bibliotheque({super.key});
  @override
  State<Bibliotheque> createState() => _BibliothequeState();
}

class _BibliothequeState extends State<Bibliotheque> {
  String filtre = 'Tous';
  static const categories = ['Tous', 'Pectoraux', 'Dos', 'Jambes', 'Épaules', 'Bras', 'Abdos'];

  @override
  Widget build(BuildContext context) {
    final liste = catalogue.where((e) => filtre == 'Tous' || e.categorie == filtre).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        const Text('Exercices', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
        const Text('Illustration de la machine + vidéo de démo sur chaque fiche.',
            style: TextStyle(color: Palette.gris)),
        const SizedBox(height: 14),
        Wrap(spacing: 8, children: [
          for (final c in categories)
            ChoiceChip(
              label: Text(c),
              selected: filtre == c,
              onSelected: (_) => setState(() => filtre = c),
            ),
        ]),
        const SizedBox(height: 16),
        for (final e in liste)
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => FicheExercice(def: e))),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(children: [
                  IllustrationMachine(type: e.machine, taille: 76),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(e.nom, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                      Text(e.muscles, style: const TextStyle(color: Palette.gris)),
                      const SizedBox(height: 4),
                      Chip(label: Text(e.categorie), visualDensity: VisualDensity.compact),
                    ]),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: Palette.gris),
                ]),
              ),
            ),
          ),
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
      appBar: AppBar(title: Text(def.nom), backgroundColor: Colors.transparent),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Center(child: IllustrationMachine(type: def.machine, taille: 220)),
        const SizedBox(height: 16),
        Text(def.muscles, style: const TextStyle(color: Palette.gris, fontSize: 16)),
        const SizedBox(height: 20),
        // Emplacement vidéo : brancher video_player / youtube_player ici.
        AspectRatio(
          aspectRatio: 16 / 9,
          child: Container(
            decoration: BoxDecoration(
              color: Palette.encre,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 56),
              SizedBox(height: 8),
              Text('Vidéo de démonstration — à brancher',
                  style: TextStyle(color: Colors.white70)),
            ]),
          ),
        ),
        const SizedBox(height: 20),
        const Text('Conseils', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const Text(
            'Échauffe-toi avec une série légère, contrôle la phase excentrique, '
            'et note chaque série pour suivre ta progression et tes PR.'),
      ]),
    );
  }
}

// ---------- Illustration vectorielle des machines ----------
class IllustrationMachine extends StatelessWidget {
  const IllustrationMachine({super.key, required this.type, this.taille = 90});
  final TypeMachine type;
  final double taille;
  @override
  Widget build(BuildContext context) => Container(
        width: taille,
        height: taille,
        decoration: BoxDecoration(
          color: Palette.indigo.withValues(alpha: .08),
          borderRadius: BorderRadius.circular(18),
        ),
        child: CustomPaint(painter: _PeintreMachine(type)),
      );
}

class _PeintreMachine extends CustomPainter {
  _PeintreMachine(this.type);
  final TypeMachine type;

  @override
  void paint(Canvas c, Size s) {
    final trait = Paint()
      ..color = Palette.indigo
      ..strokeWidth = s.width * .045
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final accent = Paint()..color = Palette.menthe;
    final plein = Paint()..color = Palette.violet;
    double x(double f) => s.width * f;
    double y(double f) => s.height * f;
    // sol
    c.drawLine(Offset(x(.12), y(.86)), Offset(x(.88), y(.86)), trait);
    switch (type) {
      case TypeMachine.banc:
        c.drawLine(Offset(x(.22), y(.62)), Offset(x(.78), y(.62)), trait); // banc
        c.drawLine(Offset(x(.30), y(.62)), Offset(x(.30), y(.86)), trait);
        c.drawLine(Offset(x(.70), y(.62)), Offset(x(.70), y(.86)), trait);
        c.drawLine(Offset(x(.18), y(.34)), Offset(x(.82), y(.34)), trait); // barre
        c.drawCircle(Offset(x(.22), y(.34)), x(.09), plein);
        c.drawCircle(Offset(x(.78), y(.34)), x(.09), plein);
        c.drawCircle(Offset(x(.50), y(.50)), x(.07), accent); // tête
      case TypeMachine.barre:
        c.drawLine(Offset(x(.14), y(.55)), Offset(x(.86), y(.55)), trait);
        for (final f in [.20, .80]) {
          c.drawCircle(Offset(x(f), y(.55)), x(.16), plein);
          c.drawCircle(Offset(x(f), y(.55)), x(.06), accent);
        }
      case TypeMachine.halteres:
        for (final f in [.32, .68]) {
          c.drawLine(Offset(x(f - .10), y(.50)), Offset(x(f + .10), y(.50)), trait);
          c.drawRRect(
              RRect.fromRectAndRadius(
                  Rect.fromCenter(center: Offset(x(f - .12), y(.50)), width: x(.09), height: y(.34)),
                  const Radius.circular(6)),
              plein);
          c.drawRRect(
              RRect.fromRectAndRadius(
                  Rect.fromCenter(center: Offset(x(f + .12), y(.50)), width: x(.09), height: y(.34)),
                  const Radius.circular(6)),
              plein);
        }
      case TypeMachine.poulie:
        c.drawLine(Offset(x(.30), y(.14)), Offset(x(.30), y(.86)), trait); // montant
        c.drawLine(Offset(x(.30), y(.14)), Offset(x(.72), y(.14)), trait);
        c.drawCircle(Offset(x(.72), y(.20)), x(.07), plein); // poulie
        c.drawLine(Offset(x(.72), y(.27)), Offset(x(.72), y(.58)), trait); // câble
        c.drawLine(Offset(x(.58), y(.58)), Offset(x(.86), y(.58)), trait); // barre de tirage
        c.drawRect(Rect.fromLTWH(x(.18), y(.66), x(.24), y(.20)), accent); // pile de poids
      case TypeMachine.presse:
        c.drawLine(Offset(x(.20), y(.86)), Offset(x(.55), y(.38)), trait);
        c.drawLine(Offset(x(.55), y(.38)), Offset(x(.82), y(.38)), trait);
        c.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(x(.62), y(.20), x(.10), y(.36)), const Radius.circular(6)),
            plein); // plateau
        c.drawCircle(Offset(x(.34), y(.66)), x(.08), accent);
      case TypeMachine.poidsCorps:
        c.drawCircle(Offset(x(.36), y(.34)), x(.09), accent); // tête
        c.drawLine(Offset(x(.40), y(.42)), Offset(x(.66), y(.62)), trait); // tronc
        c.drawLine(Offset(x(.44), y(.48)), Offset(x(.34), y(.82)), trait); // bras
        c.drawLine(Offset(x(.66), y(.62)), Offset(x(.86), y(.82)), trait); // jambes
    }
  }

  @override
  bool shouldRepaint(_PeintreMachine old) => old.type != type;
}

// ---------- Séance en direct + timer de repos ----------
class SeanceLive extends StatefulWidget {
  const SeanceLive({super.key, required this.seance});
  final Seance seance;
  @override
  State<SeanceLive> createState() => _SeanceLiveState();
}

class _SeanceLiveState extends State<SeanceLive> {
  Timer? _timer;
  DateTime? _finRepos; // horodatage de fin : reste juste même en arrière-plan
  int reposTotal = 90;

  int get reposRestant {
    if (_finRepos == null) return 0;
    final r = _finRepos!.difference(DateTime.now()).inSeconds;
    return math.max(0, r);
  }

  void _lancerRepos(int secondes) {
    reposTotal = secondes;
    _finRepos = DateTime.now().add(Duration(seconds: secondes));
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (!mounted) return;
      setState(() {});
      if (reposRestant == 0) _timer?.cancel();
      // TODO mobile : notification + vibration à la fin du repos
      // (équivalent du WorkoutTimerService Kotlin).
    });
    setState(() {});
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final restant = reposRestant;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.seance.titre),
        backgroundColor: Colors.transparent,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Terminer'),
          ),
        ],
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 120), children: [
        if (restant > 0)
          Card(
            color: Palette.indigo,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(children: [
                SizedBox(
                  width: 64,
                  height: 64,
                  child: CircularProgressIndicator(
                    value: restant / reposTotal,
                    strokeWidth: 7,
                    color: Palette.menthe,
                    backgroundColor: Colors.white24,
                  ),
                ),
                const SizedBox(width: 16),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('REPOS', style: TextStyle(color: Colors.white70, letterSpacing: 1.4)),
                  Text('${restant ~/ 60}:${(restant % 60).toString().padLeft(2, '0')}',
                      style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
                ]),
                const Spacer(),
                TextButton(
                  onPressed: () => setState(() => _finRepos = null),
                  child: const Text('Passer', style: TextStyle(color: Colors.white)),
                ),
              ]),
            ),
          ),
        for (final ex in widget.seance.exercices) _carteExercice(ex),
      ]),
    );
  }

  Widget _carteExercice(ExerciceSeance ex) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            IllustrationMachine(type: ex.def.machine, taille: 52),
            const SizedBox(width: 12),
            Expanded(
              child: Text(ex.def.nom,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            ),
            IconButton(
              icon: Icon(ex.favori ? Icons.star_rounded : Icons.star_border_rounded,
                  color: Palette.soleil),
              onPressed: () => setState(() => ex.favori = !ex.favori),
            ),
          ]),
          const SizedBox(height: 8),
          for (var i = 0; i < ex.series.length; i++) _ligneSerie(ex, i),
          TextButton.icon(
            onPressed: () => setState(() => ex.series.add(Serie())),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Ajouter une série'),
          ),
        ]),
      ),
    );
  }

  Widget _ligneSerie(ExerciceSeance ex, int i) {
    final s = ex.series[i];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        CircleAvatar(
          radius: 15,
          backgroundColor: s.echauffement
              ? Palette.soleil.withValues(alpha: .2)
              : Palette.indigo.withValues(alpha: .12),
          child: Text(s.echauffement ? 'É' : '$i',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text('${s.poids.toStringAsFixed(s.poids % 1 == 0 ? 0 : 1)} kg × ${s.reps} reps')),
        IconButton(
          icon: const Icon(Icons.remove_circle_outline_rounded),
          onPressed: () => setState(() => s.poids = math.max(0, s.poids - 2.5)),
        ),
        IconButton(
          icon: const Icon(Icons.add_circle_outline_rounded),
          onPressed: () => setState(() => s.poids += 2.5),
        ),
        Checkbox(
          value: s.faite,
          activeColor: Palette.menthe,
          onChanged: (v) {
            setState(() => s.faite = v ?? false);
            if (s.faite && !s.echauffement) _lancerRepos(90);
          },
        ),
      ]),
    );
  }
}

// ---------- Calendrier ----------
class Calendrier extends StatelessWidget {
  const Calendrier({super.key, required this.seances});
  final List<Seance> seances;
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final premier = DateTime(now.year, now.month, 1);
    final jours = DateTime(now.year, now.month + 1, 0).day;
    final decalage = premier.weekday - 1;
    final joursSeance = seances
        .where((s) => s.date.year == now.year && s.date.month == now.month)
        .map((s) => s.date.day)
        .toSet();
    return ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 32), children: [
      const Text('Calendrier', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
      Text('${now.month}/${now.year} — ${joursSeance.length} séance(s) ce mois-ci',
          style: const TextStyle(color: Palette.gris)),
      const SizedBox(height: 18),
      GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7, mainAxisSpacing: 8, crossAxisSpacing: 8),
        itemCount: decalage + jours,
        itemBuilder: (_, i) {
          if (i < decalage) return const SizedBox.shrink();
          final jour = i - decalage + 1;
          final actif = joursSeance.contains(jour);
          final aujourdhui = jour == now.day;
          return Container(
            decoration: BoxDecoration(
              color: actif ? Palette.indigo : Palette.carte,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: aujourdhui ? Palette.menthe : const Color(0xFFE7E9F2),
                  width: aujourdhui ? 2 : 1),
            ),
            alignment: Alignment.center,
            child: Text('$jour',
                style: TextStyle(
                    color: actif ? Colors.white : Palette.encre,
                    fontWeight: FontWeight.w600)),
          );
        },
      ),
    ]);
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
        parCategorie[e.def.categorie] = (parCategorie[e.def.categorie] ?? 0) + 1;
      }
    }
    final maxV = parCategorie.values.fold(1, math.max);
    return ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 32), children: [
      const Text('Statistiques', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
      const SizedBox(height: 16),
      Row(children: [
        _tuile('${seances.length}', 'séances'),
        const SizedBox(width: 12),
        _tuile('${seances.fold(0, (a, s) => a + s.exercices.length)}', 'exercices'),
      ]),
      const SizedBox(height: 24),
      const Text('Répartition musculaire',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      const SizedBox(height: 12),
      for (final e in parCategorie.entries)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(children: [
            SizedBox(width: 96, child: Text(e.key)),
            Expanded(
              child: LinearProgressIndicator(
                value: e.value / maxV,
                minHeight: 12,
                borderRadius: BorderRadius.circular(99),
                color: Palette.indigo,
                backgroundColor: Palette.indigo.withValues(alpha: .12),
              ),
            ),
            const SizedBox(width: 10),
            Text('${e.value}'),
          ]),
        ),
    ]);
  }

  Widget _tuile(String valeur, String label) => Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(valeur, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
              Text(label, style: const TextStyle(color: Palette.gris)),
            ]),
          ),
        ),
      );
}
