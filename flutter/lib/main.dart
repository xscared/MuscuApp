import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/services.dart'
    show FilteringTextInputFormatter, rootBundle, HapticFeedback, MethodChannel,
        SystemUiOverlayStyle;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

part 'programmes.dart';
part 'i18n.dart';
part 'sauvegarde.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ReglagesRepos.charger();
  await ThemeMuscu.charger();
  await Langue.charger();
  await Depart.charger();
  runApp(const MuscuApp());
}

/// Design system MuscuApp — éditorial sportif noir/blanc/volt.
/// Visuels: silhouettes pictogramme technique sans visage
/// (assets/silhouettes/ + vidéos assets/videos/), aucun rendu photo IA.
///
/// Thème clair/sombre (Arsene, 2026-12-19) : les noms historiques
/// sont sémantiques — `noir` = fond, `blanc` = texte principal.
/// `C.clair` est résolu par MuscuApp (mode + luminosité système) et
/// PaletteMuscu force le rebuild des écrans quand il change.
/// Les couleurs fixes ci-dessous servent sur les fonds imposés
/// (volt néon, image silhouette sombre) dans les deux thèmes.
abstract final class C {
  static bool clair = false;
  static Color get noir =>
      clair ? const Color(0xFFFFFFFF) : const Color(0xFF0A0A0A); // fond
  static Color get surface =>
      clair ? const Color(0xFFF2F2F2) : const Color(0xFF161616);
  static Color get ligne =>
      clair ? const Color(0xFFE1E1E1) : const Color(0xFF262626);
  static Color get blanc =>
      clair ? const Color(0xFF111111) : const Color(0xFFFFFFFF); // texte
  static Color get gris =>
      clair ? const Color(0xFF5F5F5F) : const Color(0xFF9B9B9B);
  static Color get grisFonce =>
      clair ? const Color(0xFF8A8A8A) : const Color(0xFF5C5C5C);
  // Volt néon : fonds d'accent (boutons, chips sélectionnées, barres).
  static const volt = Color(0xFFD4FF3F);
  // Volt lisible en texte/icône/bordure sur le fond courant : le néon
  // pur est illisible sur blanc, d'où le vert foncé en thème clair.
  static Color get voltTexte =>
      clair ? const Color(0xFF4E7A00) : const Color(0xFFD4FF3F);
  static const noirSurVolt = Color(0xFF0A0A0A);
  // Séance en cours (validé par Arsene le 2026-12-21 après aperçu) :
  // bouton central violet foncé, anneau violet clair, point volt.
  static const violetSeance = Color(0xFF5B21B6);
  static const violetAnneau = Color(0xFF8B5CF6);
  static Color get violetTexte =>
      clair ? const Color(0xFF5B21B6) : const Color(0xFFC4B5FD);
  static const blancSurImage = Color(0xFFFFFFFF);
  static const grisSurImage = Color(0xFFBDBDBD);
}

TextStyle get _label => TextStyle(
      color: C.gris,
      fontSize: 11,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.6,
    );

/// Choix de thème (Arsene, 2026-12-19) : Système / Sombre / Clair,
/// dans Réglages, persisté. Défaut sombre : c'est l'apparence
/// actuelle d'Arsene, on ne la change pas sans son choix.
class ThemeMuscu {
  static final mode = ValueNotifier<ThemeMode>(ThemeMode.dark);

  static bool clairEffectif(ThemeMode m, Brightness systeme) => switch (m) {
        ThemeMode.light => true,
        ThemeMode.dark => false,
        ThemeMode.system => systeme == Brightness.light,
      };

  static Future<void> charger() async {
    final sp = await SharedPreferences.getInstance();
    mode.value = switch (sp.getString('theme_mode')) {
      'system' => ThemeMode.system,
      'light' => ThemeMode.light,
      _ => ThemeMode.dark,
    };
  }

  static Future<void> choisir(ThemeMode m) async {
    mode.value = m;
    final sp = await SharedPreferences.getInstance();
    await sp.setString(
        'theme_mode',
        switch (m) {
          ThemeMode.system => 'system',
          ThemeMode.light => 'light',
          ThemeMode.dark => 'dark',
        });
  }
}

/// Notifie les écrans quand la palette effective change (choix de
/// thème ou bascule système) : chaque écran appelle
/// `PaletteMuscu.of(context)` en début de build, car les couleurs
/// C.* sont lues directement et ne dépendent pas de Theme.of.
class PaletteMuscu extends InheritedWidget {
  const PaletteMuscu({super.key, required this.clair, required super.child});
  final bool clair;
  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PaletteMuscu>()?.clair ??
      C.clair;
  @override
  bool updateShouldNotify(PaletteMuscu old) => clair != old.clair;
}

/// ---------- Motion design (Arsene, 2026-12-18) ----------
/// Animations courtes (200-600 ms), transform/opacity uniquement,
/// aucune boucle pendant la séance. Respecte le réglage système
/// « réduire les animations » (MediaQuery.disableAnimations).
bool reduireMotion(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context);

/// Point volt du bouton central pendant une séance : pulse doucement
/// (échelle + opacité) pour signaler que la séance tourne toujours,
/// même depuis un autre onglet. Statique si les animations sont
/// réduites/désactivées.
class PointSeanceEnCours extends StatefulWidget {
  const PointSeanceEnCours({super.key});

  @override
  State<PointSeanceEnCours> createState() => _PointSeanceEnCoursState();
}

class _PointSeanceEnCoursState extends State<PointSeanceEnCours>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 575),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduireMotion(context)) {
      _c.stop();
      _c.value = 1;
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduit = reduireMotion(context);
    final point = Container(
      key: const Key('indicateur-seance-en-cours'),
      width: 14,
      height: 14,
      decoration: BoxDecoration(
        color: C.volt,
        shape: BoxShape.circle,
        border: Border.all(color: C.noirSurVolt, width: 3),
      ),
    );
    if (reduit) return point;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_c.value);
        return Opacity(
          key: const Key('indicateur-seance-opacite'),
          opacity: .65 + .35 * t,
          child: Transform.scale(
            key: const Key('indicateur-seance-pulse'),
            scale: .78 + .40 * t,
            child: child,
          ),
        );
      },
      child: point,
    );
  }
}

/// Entrée douce : fondu + montée (+ léger scale optionnel), avec
/// délai pour les cascades. Ne rejoue pas aux rebuilds.
class EntreeAnimee extends StatefulWidget {
  const EntreeAnimee({
    super.key,
    required this.child,
    this.delaiMs = 0,
    this.dy = 18,
    this.scaleDebut = 1,
    this.dureeMs = 520,
  });
  final Widget child;
  final int delaiMs;
  final double dy;
  final double scaleDebut;
  final int dureeMs;
  @override
  State<EntreeAnimee> createState() => _EntreeAnimeeState();
}

class _EntreeAnimeeState extends State<EntreeAnimee>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.dureeMs + widget.delaiMs));
  bool _lance = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduireMotion(context)) {
      _c.value = 1;
    } else if (!_lance) {
      _lance = true;
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    PaletteMuscu.of(context);
    final total = widget.dureeMs + widget.delaiMs;
    final anim = CurvedAnimation(
      parent: _c,
      curve: Interval(widget.delaiMs / total, 1, curve: Curves.easeOutCubic),
    );
    return AnimatedBuilder(
      animation: anim,
      builder: (context, child) {
        final t = anim.value;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, widget.dy * (1 - t)),
            child: widget.scaleDebut == 1
                ? child
                : Transform.scale(
                    scale: widget.scaleDebut + (1 - widget.scaleDebut) * t,
                    child: child),
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Transition d'écran MuscuApp : fondu + montée légère, 380 ms.
/// Remplace MaterialPageRoute partout (séance, programmes, fiche…).
class RouteMuscu<T> extends PageRouteBuilder<T> {
  RouteMuscu({required WidgetBuilder builder})
      : super(
          pageBuilder: (context, animation, secondary) => builder(context),
          transitionDuration: const Duration(milliseconds: 380),
          reverseTransitionDuration: const Duration(milliseconds: 260),
          transitionsBuilder: (context, animation, secondary, child) {
            if (reduireMotion(context)) return child;
            final courbe =
                CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
            return FadeTransition(
              opacity: courbe,
              child: SlideTransition(
                position: Tween<Offset>(
                        begin: const Offset(0, 0.035), end: Offset.zero)
                    .animate(courbe),
                child: child,
              ),
            );
          },
        );
}

/// Entrée des dialogues (confirmation de fin, adoption de pack) :
/// fondu + scale 0.96 -> 1, sobre.
Widget transitionDialogue(BuildContext context, Animation<double> animation,
    Animation<double> secondary, Widget child) {
  if (reduireMotion(context)) return child;
  final courbe = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
  return FadeTransition(
    opacity: courbe,
    child: ScaleTransition(
      scale: Tween<double>(begin: .96, end: 1).animate(courbe),
      child: child,
    ),
  );
}

/// Dialogue MuscuApp : showGeneralDialog + transitionDialogue,
/// barrière sombre, fermeture au tap extérieur comme showDialog.
Future<T?> dialogueMuscu<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black54,
    transitionDuration: reduireMotion(context)
        ? Duration.zero
        : const Duration(milliseconds: 300),
    transitionBuilder: transitionDialogue,
    pageBuilder: (context, animation, secondary) => builder(context),
  );
}

/// Style d'animation des feuilles basses (contrôles bulle, durées,
/// choix du jour) : montée douce, pas de rebond kitsch.
const styleFeuille = AnimationStyle(
  duration: Duration(milliseconds: 380),
  reverseDuration: Duration(milliseconds: 260),
  curve: Curves.easeOutCubic,
  reverseCurve: Curves.easeInCubic,
);

String fmtDuree(int sec) =>
    '${sec ~/ 60}:${(sec % 60).toString().padLeft(2, '0')}';

/// Réglages du timer de repos, persistés (shared_preferences).
class ReglagesRepos {
  static int defaut = 90; // 1:30 par défaut, modifiable en paramètres
  static List<int> presets = [60, 120, 180]; // 1:00, 2:00, 3:00 modifiables
  // Arsene (2026-12-19) : cocher une série ouvre le choix du repos
  // (défaut/presets/perso/sans repos) au lieu de lancer 1:30 direct.
  // Réglable : désactivé = lancement direct du temps par défaut.
  static bool choixAvantLancement = true;
  // Position mémorisée de la bulle déplaçable (null = bas droite).
  static Offset? positionBulle;
  static Future<void> charger() async {
    final sp = await SharedPreferences.getInstance();
    defaut = sp.getInt('repos_defaut') ?? 90;
    presets = (sp.getStringList('repos_presets') ?? ['60', '120', '180'])
        .map(int.parse)
        .toList();
    choixAvantLancement = sp.getBool('repos_choix_avant') ?? true;
    final bx = sp.getDouble('bulle_x');
    final by = sp.getDouble('bulle_y');
    if (bx != null && by != null) positionBulle = Offset(bx, by);
  }

  static Future<void> sauver() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setInt('repos_defaut', defaut);
    await sp.setStringList('repos_presets', presets.map((e) => '$e').toList());
    await sp.setBool('repos_choix_avant', choixAvantLancement);
  }

  static Future<void> sauverPositionBulle(Offset pos) async {
    positionBulle = pos;
    final sp = await SharedPreferences.getInstance();
    await sp.setDouble('bulle_x', pos.dx);
    await sp.setDouble('bulle_y', pos.dy);
  }
}

/// Timer global par horodatage : juste même app en arrière-plan.
/// Sur Android : notification persistante avec compte à rebours
/// (chronomètre système) + vibration à la fin. La vraie bulle système
/// Android demande la permission « afficher par-dessus les autres applis »
/// (SYSTEM_ALERT_WINDOW, déclarée) ; à défaut, la notification reste
/// visible et la bulle flottante s'affiche dans l'app.
class TimerRepos {
  static final fin = ValueNotifier<DateTime?>(null);
  static final enPause = ValueNotifier<bool>(false);
  static final tick = ValueNotifier<int>(0);
  static int _restantPause = 0;
  static int total = 90;
  static Timer? _tick;
  static const _canal = MethodChannel('muscuapp/rest_timer');
  static bool _handlerInstalle = false;
  static int get restant => enPause.value
      ? _restantPause
      : fin.value == null
          ? 0
          : math.max(0,
              (fin.value!.difference(DateTime.now()).inMilliseconds + 999) ~/ 1000);
  static bool get actif => fin.value != null || enPause.value;

  static void _installerHandler() {
    if (_handlerInstalle) return;
    _handlerInstalle = true;
    _canal.setMethodCallHandler((call) async {
      if (call.method != 'timerAction') return;
      final args = Map<String, dynamic>.from(call.arguments as Map);
      final action = args['action'] as String?;
      total = (args['total'] as num?)?.toInt() ?? total;
      switch (action) {
        case 'pause':
          _restantPause =
              (((args['remainingMs'] as num?)?.toInt() ?? 0) + 999) ~/ 1000;
          _tick?.cancel();
          enPause.value = true;
          fin.value = null;
          tick.value++;
        case 'resume':
        case 'add':
          if (!(args['paused'] as bool? ?? false)) {
            enPause.value = false;
            fin.value = DateTime.fromMillisecondsSinceEpoch(
                (args['endAt'] as num?)?.toInt() ?? 0);
            _demarrerTick();
          } else {
            _restantPause =
                (((args['remainingMs'] as num?)?.toInt() ?? 0) + 999) ~/ 1000;
            tick.value++;
          }
        case 'stop':
        case 'finish':
          _tick?.cancel();
          enPause.value = false;
          fin.value = null;
          tick.value++;
      }
    });
  }

  static void _demarrerTick() {
    _tick?.cancel();
    _tick = Timer.periodic(const Duration(milliseconds: 250), (_) {
      tick.value++;
      // Le service natif gère fin, vibration et notification même si
      // Flutter est en arrière-plan; ici on ne fait que redessiner.
      if (restant == 0 && fin.value != null) {
        _tick?.cancel();
        fin.value = null;
        HapticFeedback.vibrate();
      }
    });
  }

  static Future<void> lancer(int secondes) async {
    _installerHandler();
    total = secondes;
    enPause.value = false;
    fin.value = DateTime.now().add(Duration(seconds: secondes));
    _demarrerTick();
    try {
      unawaited(_canal.invokeMethod('start', {
        'endAt': fin.value!.millisecondsSinceEpoch,
        'total': secondes,
        'title': tr('Repos en cours'),
        'doneTitle': tr('Repos terminé'),
        'doneBody': tr('À toi de jouer.'),
        'pauseLabel': tr('Pause'),
        'resumeLabel': tr('Reprendre'),
        'stopLabel': tr('Arrêter'),
        'remainingSuffix': tr('restantes'),
      }).catchError((_) => null));
    } catch (_) {}
  }

  static Future<void> arreter() async {
    _tick?.cancel();
    enPause.value = false;
    fin.value = null;
    tick.value++;
    try {
      unawaited(_canal.invokeMethod('stop').catchError((_) => null));
    } catch (_) {}
  }

  static Future<void> pause() async {
    if (fin.value == null || enPause.value) return;
    _restantPause = restant;
    _tick?.cancel();
    enPause.value = true;
    fin.value = null;
    tick.value++;
    try {
      unawaited(_canal.invokeMethod('pause').catchError((_) => null));
    } catch (_) {}
  }

  static Future<void> reprendre() async {
    if (!enPause.value) return;
    final r = _restantPause;
    enPause.value = false;
    fin.value = DateTime.now().add(Duration(seconds: r));
    _demarrerTick();
    try {
      unawaited(_canal.invokeMethod('resume').catchError((_) => null));
    } catch (_) {}
  }

  static Future<void> ouvrirReglages(String cible) async {
    _installerHandler();
    try {
      unawaited(_canal.invokeMethod('openSettings', {'target': cible}).catchError((_) => null));
    } catch (_) {}
  }
}


/// Logo MuscuApp (Arsene, 2026-12-19) : monogramme M géométrique,
/// deux montants blancs façon disques/barre et pointe volt centrale.
/// Sobre, lisible en petit, aucun effet IA. Même dessin que l'icône
/// launcher générée en CI (tools/generer_icone.py) et le vectoriel
/// Android drawable/ic_logo.xml.
class LogoMuscu extends StatelessWidget {
  const LogoMuscu({super.key, this.taille = 34});
  final double taille;
  @override
  Widget build(BuildContext context) {
    final clair = PaletteMuscu.of(context);
    return SizedBox(
      width: taille,
      height: taille,
      child: CustomPaint(painter: _PeintreLogo(clair)),
    );
  }
}

class _PeintreLogo extends CustomPainter {
  _PeintreLogo(this.clair);
  final bool clair;
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    Path poly(List<Offset> pts) {
      final path = Path()..moveTo(pts.first.dx * w, pts.first.dy * h);
      for (final p in pts.skip(1)) {
        path.lineTo(p.dx * w, p.dy * h);
      }
      return path..close();
    }

    final blanc = Paint()..color = C.blanc;
    final volt = Paint()..color = C.voltTexte;
    // Montants gauche/droite, sommets biseautés vers le centre.
    canvas.drawPath(
        poly(const [
          Offset(.06, .88), Offset(.06, .12), Offset(.27, .12),
          Offset(.27, .88),
        ]),
        blanc);
    canvas.drawPath(
        poly(const [
          Offset(.73, .88), Offset(.73, .12), Offset(.94, .12),
          Offset(.94, .88),
        ]),
        blanc);
    // Pointe centrale volt : le V du M, épais et net.
    canvas.drawPath(
        poly(const [
          Offset(.27, .12), Offset(.50, .54), Offset(.73, .12),
          Offset(.73, .36), Offset(.50, .78), Offset(.27, .36),
        ]),
        volt);
  }

  @override
  bool shouldRepaint(covariant _PeintreLogo oldDelegate) =>
      clair != oldDelegate.clair;
}

/// Clé navigateur : permet à la bulle (au-dessus des écrans) d'ouvrir
/// son panneau de contrôle.
final navigateurMuscu = GlobalKey<NavigatorState>();

/// Bulle flottante automatique : dès qu'un repos est lancé (bouton
/// défaut/preset/perso ou série terminée), le chrono passe en bulle,
/// sans bouton « Bulle » séparé. Tap = panneau pause/+30/arrêt.
class BulleRepos extends StatefulWidget {
  const BulleRepos({super.key, required this.child});
  final Widget child;
  @override
  State<BulleRepos> createState() => _BulleReposState();
}

class _BulleReposState extends State<BulleRepos> {
  static const _taille = 76.0;
  static const _marge = 16.0;
  Offset? _pos = ReglagesRepos.positionBulle;
  bool _glisse = false;
  Offset _departDoigt = Offset.zero;
  Offset _posDepart = Offset.zero;
  bool _bouge = false;

  Offset _borner(Offset pos, Size ecran) => Offset(
        pos.dx.clamp(_marge, math.max(_marge, ecran.width - _taille - _marge)),
        pos.dy.clamp(64.0, math.max(64.0, ecran.height - _taille - 96)),
      );

  void _collerAuBord(Size ecran) {
    if (_pos == null) return;
    final centre = _pos!.dx + _taille / 2;
    final x = centre < ecran.width / 2
        ? _marge
        : ecran.width - _taille - _marge;
    setState(() {
      _pos = _borner(Offset(x, _pos!.dy), ecran);
      _glisse = false;
    });
    ReglagesRepos.sauverPositionBulle(_pos!);
  }

  void _ouvrirControles() {
    final ctx = navigateurMuscu.currentContext;
    if (ctx == null) return;
    showModalBottomSheet<void>(
      context: ctx,
      sheetAnimationStyle: styleFeuille,
      backgroundColor: C.surface,
      builder: (context) => ValueListenableBuilder<int>(
        valueListenable: TimerRepos.tick,
        builder: (context, _, __) => ValueListenableBuilder<DateTime?>(
          valueListenable: TimerRepos.fin,
          builder: (context, fin, _) => ValueListenableBuilder<bool>(
            valueListenable: TimerRepos.enPause,
            builder: (context, pause, _) => Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 32),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(tr('REPOS'), style: _label),
              const SizedBox(height: 8),
              Text(fmtDuree(TimerRepos.restant),
                  style: TextStyle(
                      color: C.blanc,
                      fontSize: 64,
                      fontWeight: FontWeight.w900,
                      height: 1,
                      fontFeatures: [FontFeature.tabularFigures()])),
              const SizedBox(height: 20),
              Row(children: [
                Expanded(
                    child: OutlinedButton(
                  onPressed: () =>
                      pause ? TimerRepos.reprendre() : TimerRepos.pause(),
                  child: Text(tr(pause ? 'REPRENDRE' : 'PAUSE')),
                )),
                const SizedBox(width: 8),
                Expanded(
                    child: OutlinedButton(
                  onPressed: () => TimerRepos.lancer(TimerRepos.restant + 30),
                  child: Text(tr('+30 s')),
                )),
                const SizedBox(width: 8),
                Expanded(
                    child: FilledButton(
                  style: FilledButton.styleFrom(
                      backgroundColor: C.volt, foregroundColor: C.noirSurVolt),
                  onPressed: () {
                    TimerRepos.arreter();
                    Navigator.pop(context);
                  },
                  child: Text(tr('ARRÊTER'),
                      style: TextStyle(fontWeight: FontWeight.w900)),
                )),
              ]),
            ]),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    PaletteMuscu.of(context);
    return ValueListenableBuilder<int>(
      valueListenable: TimerRepos.tick,
      builder: (context, _, __) => ValueListenableBuilder<DateTime?>(
        valueListenable: TimerRepos.fin,
        builder: (context, fin, _) => ValueListenableBuilder<bool>(
          valueListenable: TimerRepos.enPause,
          builder: (context, pause, _) => LayoutBuilder(
            builder: (context, contraintes) {
              final ecran = Size(contraintes.maxWidth, contraintes.maxHeight);
              final pos = _borner(
                  _pos ??
                      Offset(ecran.width - _taille - _marge,
                          ecran.height - _taille - 110),
                  ecran);
              return Stack(children: [
                widget.child,
                if (TimerRepos.actif && TimerRepos.restant > 0)
                  AnimatedPositioned(
                    duration: _glisse || reduireMotion(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    left: pos.dx,
                    top: pos.dy,
                    child: EntreeAnimee(
                      dy: 10,
                      scaleDebut: .6,
                      dureeMs: 420,
                      child: Listener(
                        key: const Key('bulle-repos'),
                        behavior: HitTestBehavior.opaque,
                        // Écoute directe du doigt : le drag gagne contre
                        // le scroll de la liste derrière la bulle.
                        onPointerDown: (e) {
                                                    _departDoigt = e.position;
                          _posDepart = pos;
                          _bouge = false;
                        },
                        onPointerMove: (e) {
                          final delta = e.position - _departDoigt;
                          if (delta.distance > 8) {
                            setState(() {
                              _glisse = true;
                              _bouge = true;
                              _pos = _borner(_posDepart + delta, ecran);
                            });
                          }
                        },
                        onPointerUp: (_) {
                          if (_bouge) {
                            _collerAuBord(ecran);
                          } else {
                            _ouvrirControles();
                          }
                        },
                        onPointerCancel: (_) => _collerAuBord(ecran),
                  child: SizedBox(
                    width: 76,
                    height: 76,
                    child: Stack(alignment: Alignment.center, children: [
                      SizedBox.expand(
                          child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(
                            end: TimerRepos.total == 0
                                ? 0
                                : TimerRepos.restant / TimerRepos.total),
                        duration: reduireMotion(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 300),
                        curve: Curves.linear,
                        builder: (context, valeur, _) =>
                            CircularProgressIndicator(
                          value: valeur,
                          strokeWidth: 5,
                          color: C.voltTexte,
                          backgroundColor: C.ligne,
                        ),
                      )),
                      Container(
                        width: 62,
                        height: 62,
                        decoration: BoxDecoration(
                            color: C.noir,
                            shape: BoxShape.circle,
                            border: Border.all(color: C.ligne)),
                        alignment: Alignment.center,
                        child: Text(pause ? '❚❚' : fmtDuree(TimerRepos.restant),
                            style: TextStyle(
                                color: C.blanc,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                decoration: TextDecoration.none,
                                fontFeatures: [FontFeature.tabularFigures()])),
                      ),
                    ]),
                      ),
                    ),
                    ),
                  ),
              ]);
            },
          ),
        ),
      ),
    );
  }
}

/// Choix d'une durée mm:ss (personnalisé / paramètres).
Future<int?> choisirDuree(BuildContext context, int initial, String titre) {
  var sec = initial;
  return showModalBottomSheet<int>(
    context: context,
    sheetAnimationStyle: styleFeuille,
    backgroundColor: C.surface,
    builder: (context) => StatefulBuilder(
      builder: (context, setS) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(tr(titre).toUpperCase(), style: _label),
          const SizedBox(height: 12),
          Text(fmtDuree(sec),
              style: TextStyle(
                  color: C.blanc,
                  fontSize: 56,
                  fontWeight: FontWeight.w900,
                  fontFeatures: [FontFeature.tabularFigures()])),
          const SizedBox(height: 12),
          Wrap(spacing: 8, children: [
            for (final d in [-30, -10, -5, 5, 10, 30])
              OutlinedButton(
                  onPressed: () => setS(() => sec = math.max(5, sec + d)),
                  child: Text(d > 0 ? '+$d s' : '$d s')),
          ]),
          const SizedBox(height: 18),
          FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: C.volt,
                  foregroundColor: C.noirSurVolt,
                  minimumSize: const Size.fromHeight(52)),
              onPressed: () => Navigator.pop(context, sec),
              child: Text(tr('VALIDER'),
                  style: TextStyle(fontWeight: FontWeight.w900))),
        ]),
      ),
    ),
  );
}

ThemeData _themeMuscu(bool clair) {
  final fond = clair ? const Color(0xFFFFFFFF) : const Color(0xFF0A0A0A);
  final texte = clair ? const Color(0xFF111111) : const Color(0xFFFFFFFF);
  final surface = clair ? const Color(0xFFF2F2F2) : const Color(0xFF161616);
  final ligne = clair ? const Color(0xFFE1E1E1) : const Color(0xFF262626);
  return ThemeData(
    useMaterial3: true,
    brightness: clair ? Brightness.light : Brightness.dark,
    scaffoldBackgroundColor: fond,
    canvasColor: fond,
    colorScheme: clair
        ? const ColorScheme.light(
            primary: Color(0xFF4E7A00),
            onPrimary: Color(0xFFFFFFFF),
            surface: Color(0xFFFFFFFF),
            onSurface: Color(0xFF111111),
          )
        : const ColorScheme.dark(
            primary: C.volt,
            onPrimary: C.noirSurVolt,
            surface: Color(0xFF0A0A0A),
            onSurface: Color(0xFFFFFFFF),
          ),
    appBarTheme: AppBarTheme(
      backgroundColor: fond,
      foregroundColor: texte,
      elevation: 0,
      scrolledUnderElevation: 0,
      systemOverlayStyle: clair
          ? SystemUiOverlayStyle.dark
          : SystemUiOverlayStyle.light,
    ),
    dividerTheme: DividerThemeData(color: ligne, thickness: 1),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: surface),
    dialogTheme: DialogThemeData(backgroundColor: surface),
    snackBarTheme: SnackBarThemeData(
        backgroundColor: surface, contentTextStyle: TextStyle(color: texte)),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
          (e) => e.contains(WidgetState.selected) ? C.noirSurVolt : null),
      trackColor: WidgetStateProperty.resolveWith(
          (e) => e.contains(WidgetState.selected) ? C.volt : null),
    ),
    textSelectionTheme: TextSelectionThemeData(
        cursorColor: clair ? const Color(0xFF4E7A00) : C.volt),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: fond,
      indicatorColor: Colors.transparent,
      labelTextStyle: const WidgetStatePropertyAll(
        TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
      ),
    ),
  );
}

class MuscuApp extends StatefulWidget {
  const MuscuApp({super.key, this.maintenant});
  // Injecté par les tests pour fixer le jour de séance ; null en prod.
  final DateTime? maintenant;
  @override
  State<MuscuApp> createState() => _MuscuAppState();
}

class _MuscuAppState extends State<MuscuApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    // Mode Système : suivre le téléphone en direct, sans perdre
    // la navigation ni une séance en cours (pas de remount).
    if (ThemeMuscu.mode.value == ThemeMode.system && mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    PaletteMuscu.of(context);
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeMuscu.mode,
      builder: (context, mode, _) {
        C.clair = ThemeMuscu.clairEffectif(
            mode, WidgetsBinding.instance.platformDispatcher.platformBrightness);
        return ValueListenableBuilder<String>(
          valueListenable: Langue.code,
          builder: (context, code, _) => MaterialApp(
            locale: Locale(code),
            navigatorKey: navigateurMuscu,
            title: 'MuscuApp',
            debugShowCheckedModeBanner: false,
            theme: _themeMuscu(true),
            darkTheme: _themeMuscu(false),
            themeMode: mode,
            builder: (context, child) => PaletteMuscu(
                clair: C.clair, child: BulleRepos(child: child!)),
            // Transition premier lancement -> accueil : fondu + montée
            // de l'accueil pendant que l'écran langue s'efface en douceur.
            home: Builder(
              builder: (context) => AnimatedSwitcher(
                duration: reduireMotion(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 560),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                            begin: const Offset(0, 0.03), end: Offset.zero)
                        .animate(animation),
                    child: child,
                  ),
                ),
                child: Langue.premierLancement
                    ? ChoixLangue(key: ValueKey('langue-$code'))
                    : Coquille(
                        key: ValueKey('app-$code'),
                        maintenant: widget.maintenant),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Premier lancement (app fraîchement téléchargée) : choix de la langue,
/// puis page d'accueil. Ensuite, modifiable dans Réglages.
class ChoixLangue extends StatefulWidget {
  const ChoixLangue({super.key});
  @override
  State<ChoixLangue> createState() => _ChoixLangueState();
}

class _ChoixLangueState extends State<ChoixLangue> {
  String? _selection;

  Future<void> _choisir(String code) async {
    if (_selection != null) return;
    setState(() => _selection = code);
    // Laisser voir le retour visuel discret (coche volt) avant de basculer
    // vers l'accueil, sauf si les animations sont réduites.
    if (!reduireMotion(context)) {
      await Future<void>.delayed(const Duration(milliseconds: 380));
    }
    if (mounted) await Langue.choisir(code);
  }

  @override
  Widget build(BuildContext context) {
    PaletteMuscu.of(context);
    final entrees = Langue.disponibles.entries.toList();
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              EntreeAnimee(
                dy: -10,
                child: Row(children: [
                  const LogoMuscu(taille: 38),
                  const SizedBox(width: 12),
                  Text('MUSCUAPP',
                      style: TextStyle(
                          color: C.blanc,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2)),
                ]),
              ),
              const Spacer(),
              EntreeAnimee(
                delaiMs: 120,
                dy: 26,
                child: Text(tr('Choisis ta langue'),
                    style: TextStyle(
                        color: C.blanc,
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        height: 1)),
              ),
              const SizedBox(height: 8),
              EntreeAnimee(
                delaiMs: 200,
                child: Text('Choose your language · Elige tu idioma',
                    style: TextStyle(color: C.gris, fontSize: 14)),
              ),
              const SizedBox(height: 22),
              // Langues discrètes (Arsene, 2026-12-18) : petites lignes
              // sobres séparées par un filet, pas d'énormes boutons.
              // Cible tactile 52 dp, cascade et sélection conservées.
              for (var i = 0; i < entrees.length; i++)
                EntreeAnimee(
                  delaiMs: 260 + i * 70,
                  dy: 12,
                  child: Semantics(
                    button: true,
                    selected: _selection == entrees[i].key,
                    label: entrees[i].value,
                    child: InkWell(
                      key: Key('premier-langue-${entrees[i].key}'),
                      onTap: () => _choisir(entrees[i].key),
                      child: Container(
                        height: 52,
                        decoration: BoxDecoration(
                          border: Border(bottom: BorderSide(color: C.ligne)),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Row(children: [
                          AnimatedDefaultTextStyle(
                            duration: reduireMotion(context)
                                ? Duration.zero
                                : const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            style: TextStyle(
                              color: _selection == entrees[i].key
                                  ? C.blanc
                                  : C.gris,
                              fontSize: 16,
                              fontWeight: _selection == entrees[i].key
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                            ),
                            child: Text(entrees[i].value),
                          ),
                          const Spacer(),
                          Text(entrees[i].key.toUpperCase(),
                              style: TextStyle(
                                  color: C.grisFonce,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.4)),
                          const SizedBox(width: 10),
                          AnimatedOpacity(
                            opacity: _selection == entrees[i].key ? 1 : 0,
                            duration: reduireMotion(context)
                                ? Duration.zero
                                : const Duration(milliseconds: 200),
                            child: Icon(Icons.check,
                                size: 18, color: C.voltTexte),
                          ),
                        ]),
                      ),
                    ),
                  ),
                ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------- Modèles (entités Room de la version Kotlin) ----------
class ExerciceDef {
  const ExerciceDef(this.slug, this.nom, this.categorie, this.muscles);
  final String slug, nom, categorie, muscles;
  String get photo => 'assets/silhouettes/$slug.png';
  String get videoUrl => 'assets/videos/$slug.mp4';
}

const _p = 'assets/silhouettes';
const catalogue = <ExerciceDef>[
  ExerciceDef('seated-chest-press', 'Développé assis machine', 'Pectoraux',
      'Pecs · Triceps'),
  ExerciceDef(
      'bench-press', 'Développé couché barre', 'Pectoraux', 'Pecs · Triceps'),
  ExerciceDef('dumbbell-bench-press', 'Développé couché haltères', 'Pectoraux',
      'Pecs · Triceps'),
  ExerciceDef('incline-bench-press', 'Développé incliné', 'Pectoraux',
      'Pecs haut · Épaules'),
  ExerciceDef('pec-fly', 'Pec fly / pec deck', 'Pectoraux', 'Pecs'),
  ExerciceDef('cable-fly', 'Écarté poulie', 'Pectoraux', 'Pecs'),
  ExerciceDef('dips', 'Dips', 'Pectoraux', 'Pecs bas · Triceps'),
  ExerciceDef(
      'seated-dip-machine', 'Dips assis machine', 'Bras', 'Triceps · Pecs'),
  ExerciceDef('pushup', 'Pompes', 'Pectoraux', 'Pecs · Triceps'),
  ExerciceDef('pullup', 'Tractions', 'Dos', 'Grand dorsal · Biceps'),
  ExerciceDef('lat-pulldown', 'Tirage vertical', 'Dos', 'Grand dorsal'),
  ExerciceDef(
      'seated-cable-row', 'Tirage horizontal poulie', 'Dos', 'Dos épaisseur'),
  ExerciceDef('barbell-row', 'Rowing barre', 'Dos', 'Dorsaux · Lombaires'),
  ExerciceDef('one-arm-row', 'Rowing haltère un bras', 'Dos', 'Grand dorsal'),
  ExerciceDef('machine-row', 'Rowing machine', 'Dos', 'Dos épaisseur'),
  ExerciceDef('deadlift', 'Soulevé de terre', 'Dos', 'Chaîne postérieure'),
  ExerciceDef('shrug', 'Trapèzes (shrug)', 'Dos', 'Trapèzes'),
  ExerciceDef(
      'barbell-squat', 'Squat barre', 'Jambes', 'Quadriceps · Fessiers'),
  ExerciceDef(
      'leg-press', 'Presse à cuisses', 'Jambes', 'Quadriceps · Fessiers'),
  ExerciceDef('hack-squat', 'Hack squat', 'Jambes', 'Quadriceps'),
  ExerciceDef('leg-extension', 'Leg extension', 'Jambes', 'Quadriceps'),
  ExerciceDef('leg-curl', 'Leg curl', 'Jambes', 'Ischio-jambiers'),
  ExerciceDef('lunge', 'Fentes', 'Jambes', 'Quadriceps · Fessiers'),
  ExerciceDef('calf-raise', 'Mollets debout', 'Jambes', 'Mollets'),
  ExerciceDef(
      'overhead-press', 'Développé militaire barre', 'Épaules', 'Deltoïdes'),
  ExerciceDef('dumbbell-shoulder-press', 'Développé épaules haltères',
      'Épaules', 'Deltoïdes'),
  ExerciceDef('shoulder-press-machine', 'Développé militaire machine',
      'Épaules', 'Deltoïdes'),
  ExerciceDef(
      'lateral-raise', 'Élévations latérales', 'Épaules', 'Deltoïdes moyens'),
  ExerciceDef(
      'front-raise', 'Deltoïdes antérieurs', 'Épaules', 'Deltoïdes avant'),
  ExerciceDef('rear-delt-fly', 'Oiseau', 'Épaules', 'Deltoïdes arrière'),
  ExerciceDef('barbell-curl', 'Curl barre', 'Bras', 'Biceps'),
  ExerciceDef('dumbbell-curl', 'Curl haltères', 'Bras', 'Biceps'),
  ExerciceDef('cable-curl', 'Curl poulie barre', 'Bras', 'Biceps'),
  ExerciceDef(
      'cable-hammer-curl', 'Curl hammer poulie', 'Bras', 'Brachial · Biceps'),
  ExerciceDef(
      'triceps-pushdown', 'Extension triceps poulie', 'Bras', 'Triceps'),
  ExerciceDef(
      'overhead-triceps-extension',
      'Extension triceps au-dessus de la tête',
      'Bras',
      'Triceps (longue portion)'),
  ExerciceDef('skull-crusher', 'Barre au front', 'Bras', 'Triceps'),
  ExerciceDef('cable-crunch', 'Crunch poulie haute', 'Abdos', 'Grand droit'),
  ExerciceDef('ab-crunch-machine', 'Crunch machine', 'Abdos', 'Grand droit'),
  ExerciceDef('crunch', 'Crunch au sol', 'Abdos', 'Grand droit'),
  ExerciceDef('hanging-leg-raise', 'Relevé de jambes suspendu', 'Abdos',
      'Bas des abdos'),
  ExerciceDef('plank', 'Planche', 'Abdos', 'Gainage'),
  ExerciceDef('treadmill', 'Tapis de course', 'Cardio', 'Cardio'),
  ExerciceDef('rowing-machine', 'Rameur', 'Cardio', 'Cardio · Dos'),
  ExerciceDef('stationary-bike', 'Vélo', 'Cardio', 'Cardio · Jambes'),
];

ExerciceDef parSlug(String slug) => catalogue.firstWhere((e) => e.slug == slug);

/// Programme Haut/Bas (structure). Les poids/reps personnels sont
/// chargés depuis assets/programme_perso.json s'il est présent
/// (fichier local, non versionné dans le dépôt public).
const programme = <String, List<String>>{
  'Haut 1': [
    'seated-chest-press',
    'seated-dip-machine',
    'seated-cable-row',
    'shoulder-press-machine',
    'overhead-triceps-extension',
    'cable-curl'
  ],
  'Bas 1': [
    'barbell-squat',
    'leg-extension',
    'leg-curl',
    'cable-crunch',
    'shrug'
  ],
  'Haut 2': [
    'lat-pulldown',
    'incline-bench-press',
    'pec-fly',
    'front-raise',
    'lateral-raise',
    'cable-hammer-curl'
  ],
  'Bas 2': ['leg-press', 'leg-extension', 'leg-curl', 'cable-crunch', 'shrug'],
};

/// Jour ISO (1=lundi) -> séance préférée. Modifiable par import JSON.
var joursPreferes = <int, String>{
  2: 'Haut 1',
  3: 'Bas 1',
  5: 'Haut 2',
  6: 'Bas 2'
};

Seance seanceProgramme(String titre) => Seance(
      titre,
      DateTime.now(),
      [for (final slug in programme[titre]!) ExerciceSeance(parSlug(slug))],
    );

// ---------- Suggestions de séances ----------
/// Séance proposée prête à lancer ou à ajouter au programme.
/// Exercices issus du catalogue 45 (silhouettes sans visage).
class ExerciceSuggere {
  const ExerciceSuggere(this.slug, this.series, this.reps,
      {this.unite = 'reps'});
  final String slug;
  final int series;
  final int reps;
  final String unite; // reps | s | min | reps/jambe
  String get prescription => switch (unite) {
        's' => '$series × $reps s',
        'min' => '$series × $reps min',
        'reps/jambe' => '$series × $reps ${tr('/ jambe')}',
        _ => '$series × $reps',
      };
}

class SuggestionSeance {
  const SuggestionSeance({
    required this.id,
    required this.titre,
    required this.dureeMin,
    required this.niveau,
    required this.muscles,
    required this.exercices,
    this.reposSec = 90,
  });
  final String id, titre, niveau, muscles;
  final int dureeMin;
  final int reposSec;
  final List<ExerciceSuggere> exercices;
  ExerciceDef get imageDef => parSlug(exercices.first.slug);
  bool get jambesLourdes => id == 'legs';

  /// Séance live / programme : 1 série d'échauffement + séries prescrites.
  /// Poids à 0 : à régler pendant la séance (pas de charge inventée).
  Seance versSeance(DateTime date) => Seance(
        titre,
        date,
        [
          for (final e in exercices)
            ExerciceSeance(parSlug(e.slug), series: [
              Serie(reps: e.reps, poids: 0, echauffement: true),
              for (var i = 0; i < e.series; i++) Serie(reps: e.reps, poids: 0),
            ]),
        ],
        dureeMin: dureeMin,
      );
}

const suggestions = <SuggestionSeance>[
  SuggestionSeance(
    id: 'push',
    titre: 'Push',
    dureeMin: 50,
    niveau: 'Intermédiaire',
    muscles: 'Pectoraux · Épaules · Triceps',
    exercices: [
      ExerciceSuggere('bench-press', 4, 8),
      ExerciceSuggere('incline-bench-press', 3, 10),
      ExerciceSuggere('shoulder-press-machine', 3, 10),
      ExerciceSuggere('lateral-raise', 3, 14),
      ExerciceSuggere('triceps-pushdown', 3, 12),
    ],
  ),
  SuggestionSeance(
    id: 'pull',
    titre: 'Pull',
    dureeMin: 50,
    niveau: 'Intermédiaire',
    muscles: 'Dos · Biceps · Deltoïdes arrière',
    exercices: [
      ExerciceSuggere('lat-pulldown', 4, 10),
      ExerciceSuggere('seated-cable-row', 3, 10),
      ExerciceSuggere('one-arm-row', 3, 12),
      ExerciceSuggere('rear-delt-fly', 3, 14),
      ExerciceSuggere('cable-hammer-curl', 3, 12),
    ],
  ),
  SuggestionSeance(
    id: 'haut',
    titre: 'Haut du corps',
    dureeMin: 55,
    niveau: 'Intermédiaire',
    muscles: 'Pecs · Dos · Épaules · Bras',
    exercices: [
      ExerciceSuggere('seated-chest-press', 3, 10),
      ExerciceSuggere('lat-pulldown', 3, 10),
      ExerciceSuggere('dumbbell-shoulder-press', 3, 10),
      ExerciceSuggere('machine-row', 3, 10),
      ExerciceSuggere('dumbbell-curl', 3, 12),
      ExerciceSuggere('triceps-pushdown', 3, 12),
    ],
  ),
  SuggestionSeance(
    id: 'bras-epaules',
    titre: 'Bras + épaules',
    dureeMin: 40,
    niveau: 'Tous niveaux',
    muscles: 'Épaules · Biceps · Triceps',
    exercices: [
      ExerciceSuggere('overhead-press', 3, 8),
      ExerciceSuggere('lateral-raise', 3, 14),
      ExerciceSuggere('barbell-curl', 3, 10),
      ExerciceSuggere('skull-crusher', 3, 10),
      ExerciceSuggere('cable-hammer-curl', 2, 12),
      ExerciceSuggere('overhead-triceps-extension', 2, 12),
    ],
  ),
  SuggestionSeance(
    id: 'full-body',
    titre: 'Full body express',
    dureeMin: 30,
    niveau: 'Débutant',
    muscles: 'Corps entier',
    exercices: [
      ExerciceSuggere('leg-press', 3, 10),
      ExerciceSuggere('seated-chest-press', 3, 10),
      ExerciceSuggere('seated-cable-row', 3, 10),
      ExerciceSuggere('lunge', 2, 10, unite: 'reps/jambe'),
      ExerciceSuggere('plank', 3, 40, unite: 's'),
    ],
  ),
  SuggestionSeance(
    id: 'abdos-cardio',
    titre: 'Abdos + cardio',
    dureeMin: 30,
    niveau: 'Tous niveaux',
    muscles: 'Abdos · Gainage · Cardio',
    exercices: [
      ExerciceSuggere('rowing-machine', 1, 10, unite: 'min'),
      ExerciceSuggere('cable-crunch', 3, 14),
      ExerciceSuggere('hanging-leg-raise', 3, 12),
      ExerciceSuggere('crunch', 3, 15),
      ExerciceSuggere('plank', 3, 40, unite: 's'),
      ExerciceSuggere('stationary-bike', 1, 10, unite: 'min'),
    ],
  ),
  SuggestionSeance(
    id: 'maison',
    titre: 'Express maison',
    dureeMin: 25,
    niveau: 'Tous niveaux',
    muscles: 'Sans machine · Poids du corps',
    exercices: [
      ExerciceSuggere('pushup', 4, 15),
      ExerciceSuggere('lunge', 3, 12, unite: 'reps/jambe'),
      ExerciceSuggere('calf-raise', 3, 20),
      ExerciceSuggere('crunch', 3, 15),
      ExerciceSuggere('plank', 3, 40, unite: 's'),
    ],
  ),
  SuggestionSeance(
    id: 'legs',
    titre: 'Legs',
    dureeMin: 55,
    niveau: 'Intermédiaire',
    muscles: 'Quadriceps · Ischios · Mollets',
    exercices: [
      ExerciceSuggere('barbell-squat', 4, 6),
      ExerciceSuggere('leg-press', 3, 10),
      ExerciceSuggere('leg-curl', 3, 12),
      ExerciceSuggere('leg-extension', 3, 12),
      ExerciceSuggere('calf-raise', 4, 15),
    ],
  ),
];

/// Mention contextuelle selon le programme Haut/Bas de la semaine.
/// Sobre, sans promesse santé/médicale.
String texteContexteSuggestions(DateTime now) {
  final aujourdhui = joursPreferes[now.weekday];
  final demain = joursPreferes[now.weekday % 7 + 1];
  if (aujourdhui != null && demain != null && demain.startsWith('Bas')) {
    return 'Aujourd’hui : $aujourdhui prévu — jambes lourdes '
        'déconseillées avant $demain demain.';
  }
  if (aujourdhui != null) {
    return 'Aujourd’hui : $aujourdhui prévu. '
        'Ces suggestions complètent ta semaine Haut / Bas.';
  }
  if (demain != null) {
    return 'Repos aujourd’hui — $demain demain. '
        'Une suggestion légère peut s’ajouter si tu veux bouger.';
  }
  return 'Jour de repos dans ton programme Haut / Bas. '
      'Choisis une suggestion selon ton énergie du jour.';
}

/// Ordre adapté au contexte : haut du corps d'abord un jour Haut,
/// jambes lourdes en dernier la veille (ou le jour) d'une séance Bas.
List<SuggestionSeance> suggestionsOrdonnees(DateTime now) {
  final aujourdhui = joursPreferes[now.weekday] ?? '';
  final demain = joursPreferes[now.weekday % 7 + 1] ?? '';
  int score(SuggestionSeance s) {
    var v = 0;
    if (s.jambesLourdes &&
        (aujourdhui.startsWith('Bas') || demain.startsWith('Bas'))) {
      v += 10;
    }
    if (s.id == 'full-body' && demain.startsWith('Bas')) v += 5;
    if (aujourdhui.startsWith('Haut') &&
        const {'push', 'pull', 'haut'}.contains(s.id)) {
      v -= 2;
    }
    return v;
  }

  final indexees = suggestions.asMap().entries.toList()
    ..sort((a, b) {
      final d = score(a.value).compareTo(score(b.value));
      return d != 0 ? d : a.key.compareTo(b.key);
    });
  return [for (final e in indexees) e.value];
}

String? badgeSuggestion(SuggestionSeance s, DateTime now) {
  final demain = joursPreferes[now.weekday % 7 + 1] ?? '';
  if (s.jambesLourdes && demain.startsWith('Bas')) {
    return 'À PLACER LOIN DE ${demain.toUpperCase()}';
  }
  final aujourdhui = joursPreferes[now.weekday] ?? '';
  if (aujourdhui.startsWith('Haut') &&
      const {'push', 'pull', 'haut'}.contains(s.id)) {
    return 'COMPATIBLE AVEC AUJOURD’HUI';
  }
  return null;
}

class Serie {
  Serie({this.reps = 10, this.poids = 20, this.echauffement = false});
  int reps;
  double poids;
  bool echauffement, faite = false;
}

class ExerciceSeance {
  ExerciceSeance(this.def, {List<Serie>? series})
      : series =
            series ?? [Serie(echauffement: true), Serie(), Serie(), Serie()];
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

/// Séance prévue un jour donné, null si repos.
String? seanceDuJour(DateTime jour) => joursPreferes[jour.weekday];

const joursCourts = ['LUN', 'MAR', 'MER', 'JEU', 'VEN', 'SAM', 'DIM'];
const joursLongs = [
  'LUNDI',
  'MARDI',
  'MERCREDI',
  'JEUDI',
  'VENDREDI',
  'SAMEDI',
  'DIMANCHE'
];

/// Ce qu'on fait quand on place une séance sur un jour (Arsene,
/// 2026-12-19 : changer les jours de ses séances, création comprise).
enum ActionJour {
  /// Placer sur le jour cible (libre, ou même séance).
  assigner,

  /// Échanger avec la séance qui occupait le jour cible.
  echanger,

  /// Prendre le jour cible ; l'autre séance n'est plus récurrente
  /// ce jour-là (elle reste dans le programme et l'historique).
  remplacer,

  /// Créer/garder la séance datée sans toucher à la semaine type.
  aucun,

  /// Retirer la séance de la semaine type (historique conservé).
  retirer,
}

class ChoixJour {
  const ChoixJour(this.action, {this.retirerAnciens = false});
  final ActionJour action;

  /// Création d'un titre déjà planifié un autre jour : true =
  /// déplacer (anciens jours libérés), false = aussi ce jour.
  final bool retirerAnciens;
}

/// Applique un placement de séance récurrente. Fonction pure,
/// testée : jamais d'écrasement silencieux, l'appelant a déjà fait
/// choisir l'action en cas de collision.
Map<int, String> appliquerJour(
  Map<int, String> jours,
  String titre,
  int jourCible,
  ChoixJour choix, {
  int? jourSource,
}) {
  final out = {...jours};
  switch (choix.action) {
    case ActionJour.aucun:
      return out;
    case ActionJour.retirer:
      if (jourSource != null && out[jourSource] == titre) {
        out.remove(jourSource);
      }
      return out;
    case ActionJour.echanger:
      final autre = out[jourCible];
      if (jourSource != null && autre != null && autre != titre) {
        out[jourSource] = autre;
      }
      out[jourCible] = titre;
      return out;
    case ActionJour.assigner:
    case ActionJour.remplacer:
      if (jourSource != null &&
          jourSource != jourCible &&
          out[jourSource] == titre) {
        out.remove(jourSource);
      }
      if (choix.retirerAnciens) {
        out.removeWhere((j, t) => t == titre && j != jourCible);
      }
      out[jourCible] = titre;
      return out;
  }
}

extension _ChaineVide on String {
  String ifEmpty(String autre) => isEmpty ? autre : this;
}

/// Demande quoi faire si le placement crée un conflit, sinon
/// retourne directement l'assignation. Null = annulé.
/// - Jour cible occupé par une autre séance : échanger / remplacer
///   / sans jour récurrent / annuler.
/// - Titre déjà planifié un autre jour (création) : déplacer /
///   aussi ce jour / sans jour récurrent / annuler.
Future<ChoixJour?> demanderChoixJour(
  BuildContext context,
  String titre,
  int jourCible, {
  int? jourSource,
  bool creation = false,
}) async {
  final occupant = joursPreferes[jourCible];
  final anciens = [
    for (final e in joursPreferes.entries)
      if (e.value == titre && e.key != jourCible && e.key != jourSource) e.key
  ];
  if (occupant == titre) return const ChoixJour(ActionJour.assigner);
  if (occupant == null && (anciens.isEmpty || !creation)) {
    return const ChoixJour(ActionJour.assigner);
  }
  final collision = occupant != null;
  Widget option(Key cle, String libelle, String sousTitre, ChoixJour? choix,
          {bool accent = false}) =>
      ListTile(
        key: cle,
        contentPadding: EdgeInsets.zero,
        minTileHeight: 56,
        title: Text(tr(libelle),
            style: TextStyle(
                color: accent ? C.voltTexte : C.blanc,
                fontSize: 16,
                fontWeight: FontWeight.w800)),
        subtitle: Text(tr(sousTitre),
            style: TextStyle(color: C.gris, fontSize: 13, height: 1.35)),
        onTap: () => Navigator.pop(context, choix),
      );
  return showModalBottomSheet<ChoixJour>(
    context: context,
    sheetAnimationStyle: styleFeuille,
    backgroundColor: C.surface,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
                tr(collision
                    ? '${joursLongs[jourCible - 1]} : $occupant'
                    : '$titre · ${joursLongs[anciens.first - 1]}'),
                style: _label),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
                tr(collision
                    ? 'Ce jour est déjà pris'
                    : 'Séance déjà dans ta semaine'),
                style: TextStyle(
                    color: C.blanc,
                    fontSize: 19,
                    fontWeight: FontWeight.w900)),
          ),
          const SizedBox(height: 10),
          if (collision && jourSource != null)
            option(
                const Key('jour-echanger'),
                'Échanger les jours',
                'Les deux séances échangent leur jour',
                const ChoixJour(ActionJour.echanger),
                accent: true),
          if (collision)
            option(
                const Key('jour-remplacer'),
                'Remplacer',
                'L’autre séance reste dans ton programme, sans jour fixe',
                const ChoixJour(ActionJour.remplacer),
                accent: jourSource == null),
          if (!collision) ...[
            option(
                const Key('jour-deplacer'),
                'Déplacer',
                'Elle quitte son jour actuel pour celui-ci',
                const ChoixJour(ActionJour.assigner, retirerAnciens: true),
                accent: true),
            option(
                const Key('jour-aussi'),
                'Aussi ce jour',
                'Elle aura lieu les deux jours',
                const ChoixJour(ActionJour.assigner)),
          ],
          if (creation)
            option(
                const Key('jour-sans-recurrent'),
                'Sans jour récurrent',
                'Séance créée à cette date, semaine type inchangée',
                const ChoixJour(ActionJour.aucun)),
          option(const Key('jour-annuler'), 'Annuler', 'Ne rien changer', null),
        ]),
      ),
    ),
  );
}

/// Petite icône engrenage discrète (Arsene, 2026-12-18) : les réglages
/// vivent en haut des écrans, plus en bas à droite. Cible 48 dp.
class BoutonReglages extends StatelessWidget {
  const BoutonReglages({super.key, required this.onPressed});
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) {
    PaletteMuscu.of(context);
    return IconButton(
      key: const Key('ouvrir-reglages'),
      onPressed: onPressed,
      tooltip: tr('Ouvrir les réglages'),
      icon: Icon(Icons.settings_outlined, size: 20, color: C.gris),
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      padding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
    );
  }
}

// ---------- Coquille ----------
class Coquille extends StatefulWidget {
  const Coquille({super.key, this.maintenant});
  // Injecté par les tests (séance du jour / jour de repos).
  final DateTime? maintenant;
  @override
  State<Coquille> createState() => _CoquilleState();
}

class _CoquilleState extends State<Coquille> {
  int onglet = 0;
  // Aucune séance seedée d'office : nouvel utilisateur = départ vierge
  // (choix zéro/pack/import), utilisateur existant = données conservées,
  // ancien programme Haut/Bas restauré seulement s'il existait déjà.
  final seances = <Seance>[];
  bool _afficherDepart = false;

  /// Séance en cours conservée par la coquille (Arsene, 2026-12-19) :
  /// elle vit dans l'IndexedStack avec les onglets, donc changer
  /// d'écran ne l'arrête plus. Seuls Terminer/Abandonner la ferment.
  Seance? _seanceEnCours;
  DateTime? _debutSeanceEnCours;

  @override
  void initState() {
    super.initState();
    _chargerEtat();
  }

  /// État complet persisté (toutes les séances, poids inclus, +
  /// jours préférés) : import JSON et séances créées/adoptées
  /// survivent au redémarrage. Données uniquement sur l'appareil.
  Future<void> _chargerEtat() async {
    final sp = await SharedPreferences.getInstance();
    final brut = sp.getString('etat_v1');
    if (brut != null) {
      try {
        final r = analyserSauvegarde(brut);
        if (!mounted) return;
        setState(() {
          seances
            ..clear()
            ..addAll(r.seances);
          if (r.jours.isNotEmpty) joursPreferes = r.jours;
        });
        return;
      } catch (_) {}
    }
    if (Depart.aFaire) {
      // Installation fraîche : rien de pré-rempli, choix de départ.
      joursPreferes = {};
      if (mounted) setState(() => _afficherDepart = true);
      return;
    }
    // Utilisateur existant sans état complet : ancien programme
    // Haut/Bas conservé tel quel + poids perso local si présent.
    seances.addAll([
      seanceProgramme('Haut 1'),
      seanceProgramme('Bas 1'),
      seanceProgramme('Haut 2'),
      seanceProgramme('Bas 2'),
    ]);
    await _chargerProgrammePerso();
    final ancien = sp.getString('seances_perso');
    if (ancien != null) {
      try {
        final liste = (jsonDecode(ancien) as List).cast<Map<String, dynamic>>();
        if (!mounted) return;
        setState(() => seances.addAll([
              for (final m in liste)
                Seance(
                  m['titre'] as String,
                  DateTime.parse(m['date'] as String),
                  [
                    for (final e in m['exercices'] as List)
                      if (e is String)
                        ExerciceSeance(parSlug(e))
                      else
                        ExerciceSeance(
                          parSlug(
                              (e as Map<String, dynamic>)['slug'] as String),
                          series: [
                            for (final x in (e['series'] as List? ?? const [])
                                .cast<Map<String, dynamic>>())
                              Serie(
                                reps: (x['reps'] as num).toInt(),
                                poids: (x['poids'] as num).toDouble(),
                                echauffement: x['echauffement'] == true,
                              ),
                          ],
                        ),
                  ],
                  dureeMin: (m['dureeMin'] as num?)?.toInt() ?? 55,
                ),
            ]));
      } catch (_) {}
    }
  }

  Future<void> _sauverSeancesPerso() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString('etat_v1', exporterSauvegarde(seances, joursPreferes));
  }

  /// Applique un import confirmé : remplacement total ou ajout.
  Future<void> _appliquerImport(ResultatImport r, bool remplacer) async {
    setState(() {
      if (remplacer) {
        seances
          ..clear()
          ..addAll(r.seances);
        if (r.jours.isNotEmpty) joursPreferes = r.jours;
      } else {
        seances.insertAll(0, r.seances);
        joursPreferes = {...joursPreferes, ...r.jours};
      }
    });
    await _sauverSeancesPerso();
  }


  Future<void> _terminerDepart(String mode) async {
    await Depart.terminer(mode);
    await _sauverSeancesPerso();
    if (mounted) setState(() => _afficherDepart = false);
  }

  Future<void> _departZero() async {
    seances.clear();
    joursPreferes = {};
    await _terminerDepart('vierge');
  }

  Future<void> _departPack() async {
    await _ouvrirProgrammes();
    if (mounted && seances.isNotEmpty) await _terminerDepart('pack');
  }

  Future<void> _departImport() async {
    final fichier = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (fichier == null || !mounted) return;
    try {
      final octets = await fichier.xFile.readAsBytes();
      final resultat = analyserSauvegarde(utf8.decode(octets));
      if (!mounted) return;
      final ok = await dialogueMuscu<bool>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: C.surface,
          title: Text(tr('Importer ce programme ?'),
              style:
                  TextStyle(color: C.blanc, fontWeight: FontWeight.w900)),
          content: Text(
              '${resultat.source}\n${resultat.seances.length} ${tr('séances')} : '
              '${resultat.seances.map((x) => x.titre).join(', ')}',
              style: TextStyle(color: C.gris, height: 1.45)),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(tr('ANNULER'),
                    style: TextStyle(
                        color: C.gris, fontWeight: FontWeight.w800))),
            FilledButton(
                key: const Key('depart-import-confirmer'),
                onPressed: () => Navigator.pop(context, true),
                style: FilledButton.styleFrom(
                    backgroundColor: C.volt, foregroundColor: C.noirSurVolt),
                child: Text(tr('IMPORTER'),
                    style: const TextStyle(fontWeight: FontWeight.w900))),
          ],
        ),
      );
      if (ok != true || !mounted) return;
      await _appliquerImport(resultat, true);
      await _terminerDepart('import');
    } on FormatException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          backgroundColor: C.surface,
          content: Text(e.message,
              style: TextStyle(color: C.blanc))));
    }
  }

  Widget _ecranDepart() {
    Widget option(Key cle, IconData icone, String titre, String sousTitre,
            VoidCallback onTap,
            {bool accent = false}) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: SizedBox(
            width: double.infinity,
            height: 76,
            child: accent
                ? FilledButton(
                    key: cle,
                    onPressed: onTap,
                    style: FilledButton.styleFrom(
                        backgroundColor: C.volt,
                        foregroundColor: C.noirSurVolt,
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.symmetric(horizontal: 18)),
                    child: Row(children: [
                      Icon(icone, size: 26),
                      const SizedBox(width: 14),
                      Expanded(
                          child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text(tr(titre),
                                style: const TextStyle(
                                    fontSize: 17, fontWeight: FontWeight.w900)),
                            Text(tr(sousTitre),
                                style: const TextStyle(fontSize: 13)),
                          ])),
                    ]))
                : OutlinedButton(
                    key: cle,
                    onPressed: onTap,
                    style: OutlinedButton.styleFrom(
                        foregroundColor: C.blanc,
                        side: BorderSide(color: C.ligne),
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.symmetric(horizontal: 18)),
                    child: Row(children: [
                      Icon(icone, size: 26, color: C.voltTexte),
                      const SizedBox(width: 14),
                      Expanded(
                          child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text(tr(titre),
                                style: const TextStyle(
                                    fontSize: 17, fontWeight: FontWeight.w900)),
                            Text(tr(sousTitre),
                                style: TextStyle(
                                    fontSize: 13, color: C.gris)),
                          ])),
                    ])),
          ),
        );
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const LogoMuscu(taille: 38),
                  const SizedBox(width: 12),
                  Text('MUSCUAPP',
                      style: TextStyle(
                          color: C.blanc,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2)),
                ]),
                const Spacer(),
                Text(tr('Par où commencer ?'),
                    style: TextStyle(
                        color: C.blanc,
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        height: 1.05)),
                const SizedBox(height: 10),
                Text(
                    tr('Aucun programme imposé : choisis ton point de départ.'),
                    style: TextStyle(color: C.gris, fontSize: 15)),
                const SizedBox(height: 26),
                option(const Key('depart-zero'), Icons.add_circle_outline,
                    'Partir de zéro', 'Crée tes séances une par une',
                    _departZero,
                    accent: true),
                option(const Key('depart-pack'), Icons.grid_view_rounded,
                    'Choisir un programme', 'Packs salle / maison, PPL, split…',
                    _departPack),
                option(const Key('depart-import'), Icons.file_download_outlined,
                    'Importer un JSON', 'Backup ancienne app ou export MuscuApp',
                    _departImport),
              ]),
        ),
      ),
    );
  }

  void _messageJour(String texte) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      backgroundColor: C.surface,
      content: Text(texte, style: TextStyle(color: C.blanc)),
    ));
  }

  /// Bouton « + Nouvelle séance » : création libre ou depuis un
  /// modèle, avec choix du jour dans la semaine (Arsene, 2026-12-19).
  /// [jourInitial] vient du jour sélectionné au Calendrier.
  Future<void> _nouvelleSeance({int? jourInitial}) async {
    final resultat = await Navigator.push<ResultatNouvelleSeance>(
      context,
      RouteMuscu(
          builder: (_) => NouvelleSeance(
              jourInitial: jourInitial,
              onLancerSuggestion: _lancerSuggestion,
              onAjouterSuggestion: _ajouterSuggestion)),
    );
    if (resultat == null || !mounted) return;
    setState(() {
      seances.insert(0, resultat.seance);
      joursPreferes = appliquerJour(joursPreferes, resultat.seance.titre,
          resultat.jour, resultat.choix);
    });
    await _sauverSeancesPerso();
    if (resultat.choix.action != ActionJour.aucun) {
      _messageJour(tr('« ${resultat.seance.titre} » ajoutée le '
          '${joursCourts[resultat.jour - 1]} à ton programme.'));
    }
  }

  /// Changer le jour d'une séance récurrente existante (depuis
  /// l'Accueil ou la semaine type du Calendrier). Collision =
  /// choix explicite échanger/remplacer, jamais d'écrasement.
  Future<void> _changerJourSeance(String titre, int jourSource) async {
    final cible = await showModalBottomSheet<int>(
      context: context,
      sheetAnimationStyle: styleFeuille,
      backgroundColor: C.surface,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(tr('JOUR DE LA SÉANCE'), style: _label),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(tr(titre).toUpperCase(),
                  style: TextStyle(
                      color: C.blanc,
                      fontSize: 19,
                      fontWeight: FontWeight.w900)),
            ),
            const SizedBox(height: 10),
            for (var i = 1; i <= 7; i++)
              ListTile(
                key: Key('changer-jour-$i'),
                contentPadding: EdgeInsets.zero,
                minTileHeight: 52,
                title: Text(tr(joursLongs[i - 1]),
                    style: TextStyle(
                        color: i == jourSource ? C.voltTexte : C.blanc,
                        fontWeight: FontWeight.w800)),
                trailing: i == jourSource
                    ? Icon(Icons.check, size: 18, color: C.voltTexte)
                    : Text(joursPreferes[i] ?? tr('Repos'),
                        style: TextStyle(
                            color: joursPreferes[i] == null
                                ? C.grisFonce
                                : C.gris,
                            fontSize: 13,
                            fontWeight: FontWeight.w700)),
                onTap: () => Navigator.pop(context, i),
              ),
            ListTile(
              key: const Key('retirer-jour'),
              contentPadding: EdgeInsets.zero,
              minTileHeight: 52,
              title: Text(tr('Retirer de la semaine type'),
                  style: TextStyle(
                      color: C.gris,
                      fontSize: 15,
                      fontWeight: FontWeight.w700)),
              subtitle: Text(tr('La séance et son historique sont conservés'),
                  style: TextStyle(color: C.grisFonce, fontSize: 13)),
              onTap: () => Navigator.pop(context, 0),
            ),
          ]),
        ),
      ),
    );
    if (cible == null || !mounted || cible == jourSource) return;
    if (cible == 0) {
      setState(() => joursPreferes = appliquerJour(joursPreferes, titre,
          jourSource, const ChoixJour(ActionJour.retirer),
          jourSource: jourSource));
      await _sauverSeancesPerso();
      _messageJour('${tr('Retirée de la semaine type')} : ${tr(titre)}');
      return;
    }
    final choix =
        await demanderChoixJour(context, titre, cible, jourSource: jourSource);
    if (choix == null || !mounted) return;
    setState(() => joursPreferes = appliquerJour(
        joursPreferes, titre, cible, choix,
        jourSource: jourSource));
    await _sauverSeancesPerso();
    _messageJour(
        '${tr('Séance déplacée')} : ${tr(titre)} — ${tr(joursLongs[cible - 1])}');
  }

  /// Jour de repos touché dans la semaine type : y placer une
  /// séance existante (déplacée depuis son jour actuel si besoin).
  Future<void> _assignerJour(int jourCible) async {
    final titres = <String>{
      ...joursPreferes.values,
      for (final s in seances) s.titre,
    }.toList();
    if (titres.isEmpty) {
      await _nouvelleSeance(jourInitial: jourCible);
      return;
    }
    final titre = await showModalBottomSheet<String>(
      context: context,
      sheetAnimationStyle: styleFeuille,
      backgroundColor: C.surface,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                  '${tr(joursLongs[jourCible - 1])} · ${tr('REPOS')}',
                  style: _label),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(tr('Placer une séance ce jour'),
                  style: TextStyle(
                      color: C.blanc,
                      fontSize: 19,
                      fontWeight: FontWeight.w900)),
            ),
            const SizedBox(height: 10),
            for (final t in titres)
              ListTile(
                key: Key('assigner-$t'),
                contentPadding: EdgeInsets.zero,
                minTileHeight: 52,
                title: Text(tr(t),
                    style: TextStyle(
                        color: C.blanc, fontWeight: FontWeight.w800)),
                trailing: Text(
                    joursPreferes.entries
                            .where((e) => e.value == t)
                            .map((e) => tr(joursCourts[e.key - 1]))
                            .join(' · ')
                        .ifEmpty(tr('Sans jour fixe')),
                    style: TextStyle(color: C.gris, fontSize: 13)),
                onTap: () => Navigator.pop(context, t),
              ),
          ]),
        ),
      ),
    );
    if (titre == null || !mounted) return;
    final source = joursPreferes.entries
        .where((e) => e.value == titre)
        .map((e) => e.key)
        .firstOrNull;
    setState(() => joursPreferes = appliquerJour(joursPreferes, titre,
        jourCible, const ChoixJour(ActionJour.assigner),
        jourSource: source));
    await _sauverSeancesPerso();
    _messageJour(
        '${tr('Séance déplacée')} : ${tr(titre)} — ${tr(joursLongs[jourCible - 1])}');
  }

  void _ouvrirSeanceEnCours() {
    if (_seanceEnCours != null) setState(() => onglet = 4);
  }

  Future<void> _demarrerSeance(Seance modele) async {
    // Une seule séance live à la fois : relancer rouvre l'existante
    // au lieu d'en créer une deuxième et de perdre l'état en cours.
    if (_seanceEnCours != null) {
      _ouvrirSeanceEnCours();
      return;
    }
    final seance = Seance(
        modele.titre,
        DateTime.now(),
        [
          for (final e in modele.exercices)
            ExerciceSeance(e.def, series: [
              for (final x in e.series)
                Serie(
                    reps: x.reps, poids: x.poids, echauffement: x.echauffement),
            ]),
        ],
        dureeMin: modele.dureeMin);
    setState(() {
      _seanceEnCours = seance;
      _debutSeanceEnCours = DateTime.now();
      onglet = 4;
    });
  }

  Future<void> _terminerSeanceEnCours() async {
    final seance = _seanceEnCours;
    if (seance == null) return;
    setState(() {
      seances.insert(0, seance);
      _seanceEnCours = null;
      _debutSeanceEnCours = null;
      onglet = 0;
    });
    await _sauverSeancesPerso();
  }

  void _abandonnerSeanceEnCours() {
    setState(() {
      _seanceEnCours = null;
      _debutSeanceEnCours = null;
      onglet = 0;
    });
  }

  /// Lancer une suggestion : même flux live que le programme
  /// (timer bulle auto, confirmation de fin de séance).
  Future<void> _lancerSuggestion(SuggestionSeance suggestion) =>
      _demarrerSeance(suggestion.versSeance(DateTime.now()));

  /// Ajouter une suggestion au programme : choix du jour LUN-DIM,
  /// puis séance persistée comme les séances créées (shared_preferences),
  /// visible dans TON PROGRAMME et le Calendrier.
  Future<void> _ajouterSuggestion(SuggestionSeance suggestion) async {
    const jours = ['LUN', 'MAR', 'MER', 'JEU', 'VEN', 'SAM', 'DIM'];
    const joursLongs = [
      'LUNDI',
      'MARDI',
      'MERCREDI',
      'JEUDI',
      'VENDREDI',
      'SAMEDI',
      'DIMANCHE'
    ];
    final jour = await showModalBottomSheet<int>(
      context: context,
      sheetAnimationStyle: styleFeuille,
      backgroundColor: C.surface,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(tr('AJOUTER « ${suggestion.titre.toUpperCase()} »'),
              style: _label),
          const SizedBox(height: 6),
          Text(tr('Quel jour dans ton programme ?'),
              style: TextStyle(
                  color: C.blanc, fontSize: 17, fontWeight: FontWeight.w800)),
          if (suggestion.jambesLourdes) ...[
            const SizedBox(height: 8),
            Text(
                tr('Jambes lourdes : évite si possible la veille de '
                    'Bas 1 (mer) et Bas 2 (sam).'),
                style: TextStyle(color: C.gris, fontSize: 13, height: 1.4)),
          ],
          const SizedBox(height: 14),
          for (var i = 1; i <= 7; i++)
            ListTile(
              key: Key('suggestion-jour-$i'),
              contentPadding: EdgeInsets.zero,
              title: Text(tr(joursLongs[i - 1]),
                  style: TextStyle(
                      color: C.blanc, fontWeight: FontWeight.w800)),
              trailing: Text(
                  joursPreferes[i] ??
                      (i == DateTime.now().weekday ? tr('AUJOURD’HUI') : ''),
                  style: TextStyle(
                      color: C.voltTexte,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1)),
              onTap: () => Navigator.pop(context, i),
            ),
        ]),
      ),
    );
    if (jour == null || !mounted) return;
    final choix = await demanderChoixJour(context, suggestion.titre, jour,
        creation: true);
    if (choix == null || !mounted) return;
    final now = DateTime.now();
    var delta = jour - now.weekday;
    if (delta < 0) delta += 7;
    final date = DateTime(now.year, now.month, now.day + delta);
    setState(() {
      seances.insert(0, suggestion.versSeance(date));
      joursPreferes =
          appliquerJour(joursPreferes, suggestion.titre, jour, choix);
    });
    await _sauverSeancesPerso();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        backgroundColor: C.surface,
        content: Text(
            tr('« ${suggestion.titre} » ajoutée le '
                '${jours[jour - 1]} à ton programme.'),
            style: TextStyle(color: C.blanc)),
      ));
    }
  }

  Future<void> _ouvrirProgrammes() async {
    await Navigator.push(
      context,
      RouteMuscu(
          builder: (_) => ProgrammesPage(
                onLancer: (suggestion) {
                  Navigator.popUntil(context, (r) => r.isFirst);
                  _lancerSuggestion(suggestion);
                },
                onAjouter: _ajouterSuggestion,
                onAdopter: _adopterPack,
              )),
    );
  }

  /// Adopter un pack : confirmation explicite, programme perso
  /// Haut/Bas conservé, séances du pack ajoutées aux jours assignés.
  Future<void> _adopterPack(PackProgramme pack) async {
    const joursLongs = [
      'lundi',
      'mardi',
      'mercredi',
      'jeudi',
      'vendredi',
      'samedi',
      'dimanche'
    ];
    final ok = await dialogueMuscu<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: C.surface,
        title: Text(tr('Adopter « ${pack.titre} » ?'),
            style:
                TextStyle(color: C.blanc, fontWeight: FontWeight.w900)),
        content: Text(
            tr('${pack.jours} séances/semaine (${pack.seances.map((x) => joursLongs[x.jour - 1]).join(', ')}), '
                '${pack.dureeMin} min par séance.\n\n'
                'Ton programme perso Haut / Bas est conservé : le pack '
                's’ajoute à ton programme, il ne l’écrase pas.'),
            style: TextStyle(color: C.gris, height: 1.45)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(tr('ANNULER'),
                  style:
                      TextStyle(color: C.gris, fontWeight: FontWeight.w800))),
          FilledButton(
              key: const Key('pack-confirmer-adoption'),
              onPressed: () => Navigator.pop(context, true),
              style: FilledButton.styleFrom(
                  backgroundColor: C.volt, foregroundColor: C.noirSurVolt),
              child: Text(tr('ADOPTER LE PACK'),
                  style: TextStyle(fontWeight: FontWeight.w900))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final now = DateTime.now();
    final ajoutees = <Seance>[];
    for (final sp in pack.seances) {
      var delta = sp.jour - now.weekday;
      if (delta < 0) delta += 7;
      ajoutees.add(
          sp.seance.versSeance(DateTime(now.year, now.month, now.day + delta)));
    }
    setState(() => seances.insertAll(0, ajoutees));
    await _sauverSeancesPerso();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        backgroundColor: C.surface,
        content: Text(
            tr('Pack « ${pack.titre} » adopté : ${ajoutees.length} séances ajoutées à ton programme.'),
            style: TextStyle(color: C.blanc)),
      ));
    }
  }

  /// Applique poids/reps personnels depuis le backup importé, si présent.
  Future<void> _chargerProgrammePerso() async {
    try {
      final brut = await rootBundle.loadString('assets/programme_perso.json');
      final data = jsonDecode(brut) as Map<String, dynamic>;
      for (final s in (data['seances'] as List).cast<Map<String, dynamic>>()) {
        final cible = seances.where((x) => x.titre == s['titre']).firstOrNull;
        if (cible == null) continue;
        for (final e in (s['exercices'] as List).cast<Map<String, dynamic>>()) {
          final ex =
              cible.exercices.where((x) => x.def.slug == e['slug']).firstOrNull;
          if (ex == null) continue;
          ex.series
            ..clear()
            ..addAll([
              for (final x
                  in (e['series'] as List).cast<Map<String, dynamic>>())
                Serie(
                  reps: (x['reps'] as num).toInt(),
                  poids: (x['poids'] as num).toDouble(),
                  echauffement: x['echauffement'] == true,
                ),
            ]);
        }
      }
      if (mounted) setState(() {});
    } catch (_) {
      // Pas de fichier perso: structure du programme seule.
    }
  }

  @override
  Widget build(BuildContext context) {
    PaletteMuscu.of(context);
    if (_afficherDepart) return _ecranDepart();
    final pages = [
      Accueil(
          seances: seances,
          maintenant: widget.maintenant,
          seanceEnCours: _seanceEnCours,
          onReprendre: _ouvrirSeanceEnCours,
          onDemarrer: _seanceEnCours == null ? _demarrer : _ouvrirSeanceEnCours,
          onNouvelle: () => _nouvelleSeance(),
          onChangerJour: _changerJourSeance,
          onOuvrir: _demarrerSeance,
          onLancerSuggestion: _lancerSuggestion,
          onAjouterSuggestion: _ajouterSuggestion,
          onProgrammes: _ouvrirProgrammes,
          onReglages: _ouvrirReglages),
      Bibliotheque(onReglages: _ouvrirReglages),
      Calendrier(
          seances: seances,
          onNouvelle: (jour) => _nouvelleSeance(jourInitial: jour),
          onChangerJour: _changerJourSeance,
          onAssignerJour: _assignerJour,
          onLancerSuggestion: _lancerSuggestion,
          onAjouterSuggestion: _ajouterSuggestion,
          onReglages: _ouvrirReglages),
      Stats(seances: seances, onReglages: _ouvrirReglages),
      // Page 4 : séance live, gardée montée par l'IndexedStack.
      if (_seanceEnCours != null)
        SeanceLive(
          key: ObjectKey(_seanceEnCours),
          seance: _seanceEnCours!,
          debut: _debutSeanceEnCours,
          onMinimiser: () => setState(() => onglet = 0),
          onTerminer: _terminerSeanceEnCours,
          onAbandonner: _abandonnerSeanceEnCours,
        )
      else
        const SizedBox.shrink(),
    ];
    return PopScope(
      // Retour Android pendant une séance : on navigue, on ne perd
      // rien. Depuis la séance -> Accueil ; depuis un onglet -> séance.
      canPop: _seanceEnCours == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _seanceEnCours != null) {
          setState(() => onglet = onglet == 4 ? 0 : 4);
        }
      },
      child: Scaffold(
      body: SafeArea(
        bottom: false,
        // IndexedStack : chaque onglet et la séance live gardent leur
        // état (scroll, séries cochées, reps, chrono) en naviguant.
        child: IndexedStack(index: onglet, children: pages),
      ),
      // Navigation basse (Arsene, 2026-12-18) : Accueil, Exercices |
      // COMMENCER (bouton principal volt surélevé, au centre) |
      // Calendrier, Stats. Plus de Réglages en bas à droite : ils
      // sont en haut (engrenage discret), le centre n'est plus
      // déstabilisé.
      // Bouton principal encastré au centre, surélevé au-dessus de
      // la barre (FAB docké avec encoche).
      floatingActionButton: _boutonCommencer(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        color: C.noir,
        elevation: 0,
        height: 68,
        padding: EdgeInsets.zero,
        shape: const CircularNotchedRectangle(),
        notchMargin: 6,
        child: Row(children: [
          _onglet(Icons.home_outlined, Icons.home, 'Accueil', 0),
          _onglet(Icons.list_alt_outlined, Icons.list_alt, 'Exercices', 1),
          // Emplacement du bouton central + son libellé sous l'encoche.
          SizedBox(
            width: 76,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Text(tr(_seanceEnCours == null ? 'COMMENCER' : 'REPRENDRE'),
                    key: const Key('nav-commencer-label'),
                    maxLines: 1,
                    style: TextStyle(
                        color: _seanceEnCours == null
                            ? C.voltTexte
                            : C.violetTexte,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .6)),
              ),
            ),
          ),
          _onglet(Icons.calendar_today_outlined, Icons.calendar_today,
              'Calendrier', 2),
          _onglet(Icons.bar_chart_outlined, Icons.bar_chart, 'Stats', 3),
        ]),
      ),
      ),
    );
  }

  Widget _onglet(IconData off, IconData on, String label, int i) {
    final actif = onglet == i;
    return Expanded(
      child: Semantics(
        button: true,
        selected: actif,
        label: tr(label),
        child: InkWell(
          key: Key('nav-$label'),
          onTap: () => setState(() => onglet = i),
          child: SizedBox(
            height: 68,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedScale(
                  scale: actif ? 1.12 : 1,
                  duration: reduireMotion(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  child: Icon(actif ? on : off,
                      size: 23, color: actif ? C.voltTexte : C.grisFonce),
                ),
                const SizedBox(height: 4),
                Text(tr(label),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: actif ? C.blanc : C.grisFonce,
                        fontSize: 11,
                        fontWeight: actif ? FontWeight.w700 : FontWeight.w600)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Bouton principal central : lance la séance du jour, ou ouvre
  /// un choix sobre les jours de repos.
  Widget _boutonCommencer() {
    final repos = seanceDuJour(widget.maintenant ?? DateTime.now()) == null;
    final enCours = _seanceEnCours != null;
    return Semantics(
      button: true,
      label: tr(enCours
          ? 'REPRENDRE LA SÉANCE'
          : repos
              ? 'Choisis une séance'
              : 'COMMENCER LA SÉANCE'),
      child: SizedBox(
        width: 58,
        height: 58,
        child: FloatingActionButton(
          key: const Key('nav-commencer'),
          heroTag:
              null, // pas de Hero : évite les doublons au changement de langue
          onPressed: _demarrerCentre,
          tooltip: tr(enCours
              ? 'REPRENDRE LA SÉANCE'
              : repos
                  ? 'Choisis une séance'
                  : 'COMMENCER LA SÉANCE'),
          backgroundColor: enCours ? C.violetSeance : C.volt,
          foregroundColor: enCours ? Colors.white : C.noirSurVolt,
          elevation: 4,
          shape: CircleBorder(
            side: enCours
                ? const BorderSide(color: C.violetAnneau, width: 3)
                : BorderSide.none,
          ),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Icon(enCours ? Icons.fitness_center : Icons.play_arrow,
                  size: 30),
              if (enCours)
                const Positioned(
                  top: -11,
                  right: -11,
                  child: PointSeanceEnCours(),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _ouvrirReglages() async {
    await Navigator.push(
      context,
      RouteMuscu(
          builder: (_) => Parametres(
                onExporter: () => exporterSauvegarde(seances, joursPreferes),
                onImporter: _appliquerImport,
              )),
    );
    if (mounted) setState(() {});
  }

  /// Centre : séance du jour si prévue, sinon feuille de choix
  /// (programme Haut/Bas ou nouvelle séance).
  Future<void> _demarrerCentre() async {
    if (_seanceEnCours != null) {
      _ouvrirSeanceEnCours();
      return;
    }
    final titre = seanceDuJour(widget.maintenant ?? DateTime.now());
    if (titre != null) {
      await _demarrer();
      return;
    }
    final choix = await showModalBottomSheet<String>(
      context: context,
      sheetAnimationStyle: styleFeuille,
      backgroundColor: C.surface,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(tr('REPOS AUJOURD’HUI'), style: _label),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(tr('Choisis une séance'),
                  style: TextStyle(
                      color: C.blanc,
                      fontSize: 19,
                      fontWeight: FontWeight.w900)),
            ),
            const SizedBox(height: 10),
            for (final t in seances.map((x) => x.titre).toSet())
              ListTile(
                key: Key('centre-seance-$t'),
                contentPadding: EdgeInsets.zero,
                minTileHeight: 52,
                title: Text(tr(t),
                    style: TextStyle(
                        color: C.blanc, fontWeight: FontWeight.w800)),
                trailing: Icon(Icons.play_arrow, color: C.voltTexte, size: 20),
                onTap: () => Navigator.pop(context, t),
              ),
            ListTile(
              key: const Key('centre-nouvelle-seance'),
              contentPadding: EdgeInsets.zero,
              minTileHeight: 52,
              title: Text(tr('NOUVELLE SÉANCE'),
                  style: TextStyle(
                      color: C.voltTexte, fontWeight: FontWeight.w800)),
              trailing: Icon(Icons.add, color: C.voltTexte, size: 20),
              onTap: () => Navigator.pop(context, '__nouvelle__'),
            ),
          ]),
        ),
      ),
    );
    if (choix == null || !mounted) return;
    if (choix == '__nouvelle__') {
      await _nouvelleSeance();
    } else {
      final modele = seances.where((x) => x.titre == choix).firstOrNull;
      if (modele != null) await _demarrerSeance(modele);
    }
  }

  Future<void> _demarrer() async {
    if (_seanceEnCours != null) {
      _ouvrirSeanceEnCours();
      return;
    }
    final titre = seanceDuJour(widget.maintenant ?? DateTime.now());
    if (titre == null) {
      await _nouvelleSeance();
      return;
    }
    final modele = seances.where((x) => x.titre == titre).firstOrNull ??
        seanceProgramme(titre);
    await _demarrerSeance(modele);
  }
}

// ---------- Accueil ----------
class Accueil extends StatelessWidget {
  const Accueil(
      {super.key,
      required this.seances,
      this.maintenant,
      required this.onDemarrer,
      required this.onNouvelle,
      required this.onChangerJour,
      required this.onOuvrir,
      required this.onLancerSuggestion,
      required this.onAjouterSuggestion,
      required this.onProgrammes,
      required this.onReglages,
      this.seanceEnCours,
      this.onReprendre});
  final List<Seance> seances;
  final DateTime? maintenant;
  final Seance? seanceEnCours;
  final VoidCallback? onReprendre;
  final VoidCallback onDemarrer;
  final VoidCallback onNouvelle;
  final void Function(String titre, int jourSource) onChangerJour;
  final void Function(Seance) onOuvrir;
  final void Function(SuggestionSeance) onLancerSuggestion;
  final void Function(SuggestionSeance) onAjouterSuggestion;
  final VoidCallback onProgrammes;
  final VoidCallback onReglages;

  @override
  Widget build(BuildContext context) {
    PaletteMuscu.of(context);
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        // Barre supérieure sobre : wordmark + prénom + engrenage discret.
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 8, 4),
          child: Row(
            children: [
              const LogoMuscu(taille: 30),
              const SizedBox(width: 10),
              Text(tr('MUSCU'),
                  style: TextStyle(
                      color: C.blanc,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2)),
              const Spacer(),
              Text(tr('ARSENE'), style: _label),
              BoutonReglages(onPressed: onReglages),
            ],
          ),
        ),
        if (seanceEnCours != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Material(
              color: C.volt,
              borderRadius: BorderRadius.circular(4),
              child: InkWell(
                key: const Key('reprendre-seance'),
                onTap: onReprendre,
                borderRadius: BorderRadius.circular(4),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(children: [
                    Icon(Icons.play_arrow, color: C.noirSurVolt, size: 24),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${tr('Séance en cours')} · ${tr(seanceEnCours!.titre)}',
                        style: TextStyle(
                            color: C.noirSurVolt,
                            fontSize: 15,
                            fontWeight: FontWeight.w900),
                      ),
                    ),
                    Text(tr('REPRENDRE'),
                        style: TextStyle(
                            color: C.noirSurVolt,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            letterSpacing: .8)),
                  ]),
                ),
              ),
            ),
          ),
        // Hero silhouette plein cadre, titre massif par-dessus.
        Stack(
          children: [
            // Hero silhouette qui se révèle : léger dézoom + fondu.
            ClipRect(
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: 1),
                duration: reduireMotion(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (context, t, child) => Opacity(
                  opacity: .25 + .75 * t,
                  child: Transform.scale(scale: 1.08 - .08 * t, child: child),
                ),
                child: Image.asset('$_p/hero.png',
                    height: 420, width: double.infinity, fit: BoxFit.cover),
              ),
            ),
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
                  EntreeAnimee(
                    delaiMs: 180,
                    dy: 14,
                    child: Text(
                        '${tr('AUJOURD’HUI')} · ${tr(joursPreferes[(maintenant ?? DateTime.now()).weekday] ?? 'REPOS')}'
                            .toUpperCase(),
                        style: const TextStyle(
                            color: C.grisSurImage,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.6)),
                  ),
                  const SizedBox(height: 8),
                  EntreeAnimee(
                    delaiMs: 260,
                    dy: 30,
                    child: Text(
                        tr(joursPreferes[(maintenant ?? DateTime.now()).weekday] ??
                                (seances.isEmpty ? 'À toi de jouer' : 'Repos'))
                            .toUpperCase()
                            .replaceAll(' ', '\n'),
                        style: const TextStyle(
                            color: C.blancSurImage,
                            fontSize: 56,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -1,
                            height: .95)),
                  ),
                  const SizedBox(height: 10),
                  EntreeAnimee(
                    delaiMs: 360,
                    child: Text(
                        tr(seances.isEmpty
                            ? 'Crée ta première séance ou choisis un programme'
                            : 'Ton programme — ${seances.length} séances'),
                        style:
                            TextStyle(color: C.grisSurImage, fontSize: 14)),
                  ),
                  const SizedBox(height: 18),
                  EntreeAnimee(
                    delaiMs: 440,
                    dy: 16,
                    child: SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: FilledButton(
                        onPressed: onDemarrer,
                        style: FilledButton.styleFrom(
                          backgroundColor: C.volt,
                          foregroundColor: C.noirSurVolt,
                          shape: const RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.all(Radius.circular(4))),
                          textStyle: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              letterSpacing: .4),
                        ),
                        child: Text(tr(seanceEnCours == null
                            ? 'COMMENCER LA SÉANCE'
                            : 'REPRENDRE LA SÉANCE')),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        EntreeAnimee(
          delaiMs: 120,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                onPressed: onNouvelle,
                icon: const Icon(Icons.add, size: 20),
                label: Text(tr('NOUVELLE SÉANCE')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: C.voltTexte,
                  side: BorderSide(color: C.voltTexte, width: 1.4),
                  shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.all(Radius.circular(4))),
                  textStyle: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: .4),
                ),
              ),
            ),
          ),
        ),

        EntreeAnimee(
          delaiMs: 190,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton.icon(
                key: const Key('ouvrir-programmes'),
                onPressed: onProgrammes,
                icon: const Icon(Icons.grid_view_rounded, size: 20),
                label: Text(tr('PROGRAMMES · SALLE / MAISON · PPL · SPLIT')),
                style: FilledButton.styleFrom(
                  backgroundColor: C.surface,
                  foregroundColor: C.blanc,
                  side: BorderSide(color: C.ligne, width: 1.2),
                  shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.all(Radius.circular(4))),
                  textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      letterSpacing: .3),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(20, 28, 20, 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(child: Text(tr('TON PROGRAMME'), style: _label)),
              if (joursPreferes.isNotEmpty)
                Text(
                    (joursPreferes.keys.toList()..sort())
                        .map((j) => tr(joursCourts[j - 1]))
                        .join(' · '),
                  style: TextStyle(
                      color: C.voltTexte,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.6)),
            ],
          ),
        ),
        if (seances.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            child: Text(tr('Aucune séance pour le moment.'),
                style: TextStyle(color: C.gris, fontSize: 14)),
          ),
        for (var i = 0; i < seances.length; i++)
          EntreeAnimee(
              delaiMs: 60 + (i > 5 ? 5 : i) * 55,
              dy: 14,
              child: _ligneHistorique(seances[i])),
        // Suggestions après le programme : une séance créée/ajoutée
        // reste visible immédiatement en haut de TON PROGRAMME.
        SectionSuggestions(
            onLancer: onLancerSuggestion, onAjouter: onAjouterSuggestion),
        const SizedBox(height: 32),
      ],
    );
  }

  Widget _ligneHistorique(Seance s) {
    const mois = [
      'JANV',
      'FÉVR',
      'MARS.',
      'AVR',
      'MAI.',
      'JUIN.',
      'JUIL',
      'AOÛT.',
      'SEPT',
      'OCT',
      'NOV',
      'DÉC'
    ];
    return InkWell(
      onTap: () => onOuvrir(s),
      child: Container(
        decoration: BoxDecoration(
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
                  Text(tr('${s.date.day}'),
                      style: TextStyle(
                          color: C.blanc,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          height: 1)),
                  Text(tr(mois[s.date.month - 1]), style: _label),
                ],
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr(s.titre).toUpperCase(),
                      style: TextStyle(
                          color: C.blanc,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: .3)),
                  const SizedBox(height: 3),
                  Text(
                      tr('${s.exercices.length} exercices · ${s.dureeMin} min'),
                      style: TextStyle(color: C.gris, fontSize: 13)),
                  if (joursPreferes.values.contains(s.titre)) ...[
                    const SizedBox(height: 3),
                    Text(
                        joursPreferes.entries
                            .where((e) => e.value == s.titre)
                            .map((e) => tr(joursLongs[e.key - 1]))
                            .join(' · '),
                        style: TextStyle(
                            color: C.voltTexte,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2)),
                  ],
                ],
              ),
            ),
            if (joursPreferes.values.contains(s.titre))
              IconButton(
                key: Key('accueil-changer-jour-${s.titre}'),
                tooltip: tr('Changer le jour'),
                icon: Icon(Icons.calendar_month_outlined,
                    color: C.gris, size: 20),
                constraints:
                    const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: () => onChangerJour(
                    s.titre,
                    joursPreferes.entries
                        .firstWhere((e) => e.value == s.titre)
                        .key),
              ),
            Icon(Icons.play_arrow, color: C.voltTexte, size: 22),
          ],
        ),
      ),
    );
  }
}

// ---------- Section Suggestions (Accueil / page dédiée) ----------
class SectionSuggestions extends StatelessWidget {
  const SectionSuggestions(
      {super.key, required this.onLancer, required this.onAjouter});
  final void Function(SuggestionSeance) onLancer;
  final void Function(SuggestionSeance) onAjouter;

  @override
  Widget build(BuildContext context) {
    PaletteMuscu.of(context);
    final now = DateTime.now();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: EdgeInsets.fromLTRB(20, 28, 20, 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(child: Text(tr('SUGGESTIONS'), style: _label)),
            Text(tr('PRÊTES À LANCER'),
                style: TextStyle(
                    color: C.voltTexte,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.6)),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
        child: Text(tr(texteContexteSuggestions(now)),
            style: TextStyle(color: C.gris, fontSize: 13, height: 1.4)),
      ),
      for (var i = 0; i < suggestionsOrdonnees(now).length; i++)
        EntreeAnimee(
          delaiMs: (i > 4 ? 4 : i) * 70,
          dy: 20,
          child: CarteSuggestion(
              suggestion: suggestionsOrdonnees(now)[i],
              badge: badgeSuggestion(suggestionsOrdonnees(now)[i], now),
              onLancer: () => onLancer(suggestionsOrdonnees(now)[i]),
              onAjouter: () => onAjouter(suggestionsOrdonnees(now)[i])),
        ),
    ]);
  }
}

class CarteSuggestion extends StatelessWidget {
  const CarteSuggestion(
      {super.key,
      required this.suggestion,
      required this.badge,
      required this.onLancer,
      required this.onAjouter});
  final SuggestionSeance suggestion;
  final String? badge;
  final VoidCallback onLancer;
  final VoidCallback onAjouter;

  @override
  Widget build(BuildContext context) {
    PaletteMuscu.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: C.surface,
        border: Border.all(color: C.ligne),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Image.asset(suggestion.imageDef.photo,
              width: 84, height: 84, fit: BoxFit.cover),
          const SizedBox(width: 14),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr(suggestion.titre).toUpperCase(),
                  style: TextStyle(
                      color: C.blanc,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      letterSpacing: .3)),
              const SizedBox(height: 4),
              Text(
                  '${suggestion.dureeMin} MIN · '
                  '${tr(suggestion.niveau).toUpperCase()}',
                  style: TextStyle(
                      color: C.voltTexte,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2)),
              const SizedBox(height: 4),
              Text(tr(suggestion.muscles),
                  style: TextStyle(color: C.gris, fontSize: 13)),
              if (badge != null) ...[
                const SizedBox(height: 6),
                Text(tr(badge!),
                    style: TextStyle(
                        color: C.blanc,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1)),
              ],
            ]),
          ),
        ]),
        const SizedBox(height: 12),
        const Divider(height: 1),
        const SizedBox(height: 10),
        for (final e in suggestion.exercices)
          Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Row(children: [
              Expanded(
                  child: Text(tr(parSlug(e.slug).nom),
                      style: TextStyle(color: C.blanc, fontSize: 14))),
              Text(e.prescription,
                  style: TextStyle(
                      color: C.voltTexte,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      fontFeatures: [FontFeature.tabularFigures()])),
            ]),
          ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: SizedBox(
              height: 48,
              child: FilledButton(
                key: Key('suggestion-lancer-${suggestion.id}'),
                onPressed: onLancer,
                style: FilledButton.styleFrom(
                  backgroundColor: C.volt,
                  foregroundColor: C.noirSurVolt,
                  shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.all(Radius.circular(4))),
                  textStyle: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w900),
                ),
                child: Text(tr('LANCER')),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SizedBox(
              height: 48,
              child: OutlinedButton(
                key: Key('suggestion-ajouter-${suggestion.id}'),
                onPressed: onAjouter,
                style: OutlinedButton.styleFrom(
                  foregroundColor: C.blanc,
                  side: BorderSide(color: C.ligne, width: 1.2),
                  shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.all(Radius.circular(4))),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  textStyle: const TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w800),
                ),
                child: Text(tr('AJOUTER À MON PROGRAMME'),
                    textAlign: TextAlign.center),
              ),
            ),
          ),
        ]),
      ]),
    );
  }
}

/// Page suggestions (depuis Nouvelle séance / Calendrier).
/// Lancer referme la pile jusqu'à l'Accueil puis ouvre la séance live.
class SuggestionsPage extends StatelessWidget {
  const SuggestionsPage(
      {super.key, required this.onLancer, required this.onAjouter});
  final void Function(SuggestionSeance) onLancer;
  final void Function(SuggestionSeance) onAjouter;

  @override
  Widget build(BuildContext context) {
    PaletteMuscu.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('SUGGESTIONS'),
            style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: .5)),
      ),
      body: ListView(children: [
        SectionSuggestions(
          onLancer: (suggestion) {
            Navigator.popUntil(context, (route) => route.isFirst);
            onLancer(suggestion);
          },
          onAjouter: onAjouter,
        ),
        const SizedBox(height: 20),
      ]),
    );
  }
}

// ---------- Nouvelle séance ----------
/// Création d'une séance : libre ou depuis un modèle (Haut 1, Bas 1…),
/// nom, jour, exercices choisis dans la bibliothèque.
class ResultatNouvelleSeance {
  const ResultatNouvelleSeance(this.seance, this.jour, this.choix);
  final Seance seance;
  final int jour; // jour ISO choisi dans la semaine
  final ChoixJour choix;
}

class NouvelleSeance extends StatefulWidget {
  const NouvelleSeance(
      {super.key,
      this.jourInitial,
      this.onLancerSuggestion,
      this.onAjouterSuggestion});
  final int? jourInitial;
  final void Function(SuggestionSeance)? onLancerSuggestion;
  final void Function(SuggestionSeance)? onAjouterSuggestion;
  @override
  State<NouvelleSeance> createState() => _NouvelleSeanceState();
}

class _NouvelleSeanceState extends State<NouvelleSeance> {
  final _nom = TextEditingController();
  String _source = 'Libre';
  late int _jour = widget.jourInitial ?? DateTime.now().weekday; // 1 = lundi
  final _choisis = <String>{};
  String _categorie = 'Tout';

  DateTime get _date {
    final now = DateTime.now();
    var delta = _jour - now.weekday;
    if (delta < 0) delta += 7;
    return DateTime(now.year, now.month, now.day + delta);
  }

  void _appliquerSource(String source) {
    setState(() {
      _source = source;
      _choisis
        ..clear()
        ..addAll(programme[source] ?? const []);
      if (source != 'Libre' && _nom.text.trim().isEmpty) _nom.text = source;
    });
  }

  Future<void> _enregistrer() async {
    final titre = _nom.text.trim().isEmpty ? 'Séance libre' : _nom.text.trim();
    // Collision / titre déjà planifié : choix explicite avant de
    // fermer, annuler revient au formulaire sans rien perdre.
    final choix =
        await demanderChoixJour(context, titre, _jour, creation: true);
    if (choix == null || !mounted) return;
    Navigator.pop(
        context,
        ResultatNouvelleSeance(
            Seance(titre, _date,
                [for (final slug in _choisis) ExerciceSeance(parSlug(slug))]),
            _jour,
            choix));
  }

  @override
  Widget build(BuildContext context) {
    PaletteMuscu.of(context);
    const jours = ['LUN', 'MAR', 'MER', 'JEU', 'VEN', 'SAM', 'DIM'];
    final categories = [
      'Tout',
      ...{for (final e in catalogue) e.categorie}
    ];
    final visibles = catalogue
        .where((e) => _categorie == 'Tout' || e.categorie == _categorie)
        .toList();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: C.noir,
        foregroundColor: C.blanc,
        title: Text(tr('NOUVELLE SÉANCE'),
            style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: .5)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
        children: [
          if (widget.onLancerSuggestion != null &&
              widget.onAjouterSuggestion != null) ...[
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  RouteMuscu(
                      builder: (_) => SuggestionsPage(
                          onLancer: widget.onLancerSuggestion!,
                          onAjouter: widget.onAjouterSuggestion!)),
                ),
                icon: const Icon(Icons.bolt, size: 20),
                label: Text(tr('VOIR LES SUGGESTIONS')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: C.voltTexte,
                  side: BorderSide(color: C.voltTexte, width: 1.4),
                  shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.all(Radius.circular(4))),
                  textStyle: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w800),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
          Text(tr('NOM DE LA SÉANCE'), style: _label),
          const SizedBox(height: 8),
          TextField(
            controller: _nom,
            style: TextStyle(color: C.blanc, fontSize: 17),
            decoration: InputDecoration(
              hintText: tr('Ex. Haut 3, Bras, Séance libre…'),
              hintStyle: TextStyle(color: C.grisFonce),
              enabledBorder:
                  OutlineInputBorder(borderSide: BorderSide(color: C.ligne)),
              focusedBorder:
                  OutlineInputBorder(borderSide: BorderSide(color: C.voltTexte)),
            ),
          ),
          const SizedBox(height: 24),
          Text(tr('PARTIR DE'), style: _label),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final s in ['Libre', ...programme.keys])
              ChoiceChip(
                label: Text(tr(s == 'Libre' ? 'Séance libre vide' : s)),
                selected: _source == s,
                onSelected: (_) => _appliquerSource(s),
                selectedColor: C.volt,
                backgroundColor: C.surface,
                labelStyle: TextStyle(
                    color: _source == s ? C.noirSurVolt : C.blanc,
                    fontWeight: FontWeight.w700),
                side: BorderSide(color: C.ligne),
              ),
          ]),
          const SizedBox(height: 24),
          Text(tr('JOUR DANS TON PROGRAMME'), style: _label),
          const SizedBox(height: 10),
          Row(children: [
            for (var i = 1; i <= 7; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: ChoiceChip(
                    key: Key('jour-chip-$i'),
                    label: Text(tr(jours[i - 1])),
                    selected: _jour == i,
                    onSelected: (_) => setState(() => _jour = i),
                    selectedColor: C.volt,
                    backgroundColor: C.surface,
                    labelStyle: TextStyle(
                        color: _jour == i ? C.noirSurVolt : C.blanc,
                        fontWeight: FontWeight.w700,
                        fontSize: 12),
                    side: BorderSide(color: C.ligne),
                    showCheckmark: false,
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: EdgeInsets.zero,
                    labelPadding: const EdgeInsets.symmetric(horizontal: 2),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 8),
          Text(
              joursPreferes[_jour] == null
                  ? tr('${joursLongs[_jour - 1]} : jour libre')
                  : tr('${joursLongs[_jour - 1]} : ${joursPreferes[_jour]}'),
              style: TextStyle(color: C.gris, fontSize: 13)),
          const SizedBox(height: 24),
          Text(
              tr('EXERCICES · ${_choisis.length} CHOISI${_choisis.length > 1 ? 'S' : ''}'),
              style: _label),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final cat in categories)
              ChoiceChip(
                label: Text(tr(cat)),
                selected: _categorie == cat,
                onSelected: (_) => setState(() => _categorie = cat),
                selectedColor: C.blanc,
                backgroundColor: C.surface,
                labelStyle: TextStyle(
                    color: _categorie == cat ? C.noir : C.blanc,
                    fontWeight: FontWeight.w700),
                side: BorderSide(color: C.ligne),
              ),
          ]),
          const SizedBox(height: 8),
          for (final e in visibles)
            CheckboxListTile(
              value: _choisis.contains(e.slug),
              onChanged: (v) => setState(
                  () => v! ? _choisis.add(e.slug) : _choisis.remove(e.slug)),
              activeColor: C.volt,
              checkColor: C.noirSurVolt,
              contentPadding: EdgeInsets.zero,
              secondary: Image.asset(e.photo,
                  width: 52, height: 52, fit: BoxFit.cover),
              title: Text(tr(e.nom),
                  style: TextStyle(
                      color: C.blanc, fontWeight: FontWeight.w700)),
              subtitle: Text(tr('${e.categorie} · ${e.muscles}'),
                  style: TextStyle(color: C.gris, fontSize: 12)),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: SizedBox(
            height: 54,
            child: FilledButton(
              onPressed: _choisis.isEmpty ? null : _enregistrer,
              style: FilledButton.styleFrom(
                backgroundColor: C.volt,
                foregroundColor: C.noirSurVolt,
                disabledBackgroundColor: C.surface,
                shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(4))),
                textStyle:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
              child: Text(tr(_choisis.isEmpty
                  ? 'CHOISIS AU MOINS 1 EXERCICE'
                  : 'ENREGISTRER LA SÉANCE')),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------- Bibliothèque ----------
class Bibliotheque extends StatefulWidget {
  const Bibliotheque({super.key, required this.onReglages});
  final VoidCallback onReglages;
  @override
  State<Bibliotheque> createState() => _BibliothequeState();
}

class _BibliothequeState extends State<Bibliotheque> {
  String filtre = 'Tous';
  static const categories = [
    'Tous',
    'Pectoraux',
    'Dos',
    'Jambes',
    'Épaules',
    'Bras',
    'Abdos',
    'Cardio'
  ];

  @override
  Widget build(BuildContext context) {
    PaletteMuscu.of(context);
    final liste = catalogue
        .where((e) => filtre == 'Tous' || e.categorie == filtre)
        .toList();
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 8, 4),
          child: Row(children: [
            Expanded(
              child: Text(tr('EXERCICES'),
                  style: TextStyle(
                      color: C.blanc,
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -.5)),
            ),
            BoutonReglages(onPressed: widget.onReglages),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Text(
              tr('${catalogue.length} mouvements · silhouette et vidéo sur chaque fiche'),
              style: TextStyle(color: C.gris, fontSize: 13)),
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
                          color: filtre == c ? C.voltTexte : Colors.transparent,
                          width: 2,
                        ),
                      ),
                    ),
                    child: Text(tr(c).toUpperCase(),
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
        for (var i = 0; i < liste.length; i++)
          EntreeAnimee(
            key: ValueKey('exo-${liste[i].slug}'),
            delaiMs: (i > 6 ? 6 : i) * 45,
            dy: 14,
            child: _ligneExercice(liste[i]),
          ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _ligneExercice(ExerciceDef e) {
    return InkWell(
      onTap: () => Navigator.push(
          context, RouteMuscu(builder: (_) => FicheExercice(def: e))),
      child: Container(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: C.ligne)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          children: [
            Image.asset(e.photo, width: 72, height: 72, fit: BoxFit.cover),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr(e.nom),
                      style: TextStyle(
                          color: C.blanc,
                          fontSize: 16,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 3),
                  Text(tr('${e.categorie} · ${e.muscles}'),
                      style: TextStyle(color: C.gris, fontSize: 13)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward, color: C.grisFonce, size: 18),
          ],
        ),
      ),
    );
  }
}

class FicheExercice extends StatelessWidget {
  const FicheExercice({super.key, required this.def});
  final ExerciceDef def;
  @override
  Widget build(BuildContext context) {
    PaletteMuscu.of(context);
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
                    icon: Icon(Icons.arrow_back, color: C.blanc),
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
                    Text(tr(def.categorie).toUpperCase(),
                        style: const TextStyle(
                            color: C.grisSurImage,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.6)),
                    const SizedBox(height: 6),
                    Text(tr(def.nom).toUpperCase(),
                        style: const TextStyle(
                            color: C.blancSurImage,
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
                Text(tr('MUSCLES CIBLÉS'), style: _label),
                const SizedBox(height: 6),
                Text(tr(def.muscles),
                    style: TextStyle(color: C.blanc, fontSize: 16)),
                const SizedBox(height: 28),
                Text(tr('DÉMONSTRATION'), style: _label),
                const SizedBox(height: 10),
                // Vidéo silhouette du mouvement, en boucle, muette.
                VideoSilhouette(def: def),
                const SizedBox(height: 28),
                Text(tr('EXÉCUTION'), style: _label),
                const SizedBox(height: 12),
                _etape('01',
                    'Échauffe-toi avec une série légère, sans aller à l’échec.'),
                _etape('02',
                    'Contrôle la phase excentrique, 2 secondes de descente.'),
                _etape('03',
                    'Note chaque série : c’est ce qui fait progresser tes charges.'),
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
                style: TextStyle(
                    color: C.voltTexte, fontSize: 15, fontWeight: FontWeight.w800)),
            const SizedBox(width: 16),
            Expanded(
              child: Text(tr(texte),
                  style: TextStyle(
                      color: C.gris, fontSize: 15, height: 1.45)),
            ),
          ],
        ),
      );
}

/// Lecture en boucle de la vidéo silhouette d'un exercice.
/// Silhouette de repli si la vidéo est absente (binaires non dézippés).
class VideoSilhouette extends StatefulWidget {
  const VideoSilhouette({super.key, required this.def});
  final ExerciceDef def;
  @override
  State<VideoSilhouette> createState() => _VideoSilhouetteState();
}

class _VideoSilhouetteState extends State<VideoSilhouette> {
  VideoPlayerController? _ctrl;
  bool _echec = false;

  @override
  void initState() {
    super.initState();
    final c = VideoPlayerController.asset(widget.def.videoUrl);
    _ctrl = c;
    c.initialize().then((_) async {
      if (!mounted) return;
      await c.setLooping(true);
      await c.setVolume(0);
      await c.play();
      if (mounted) setState(() {});
    }).catchError((_) {
      if (mounted) setState(() => _echec = true);
    });
  }

  @override
  void dispose() {
    _ctrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    PaletteMuscu.of(context);
    final c = _ctrl;
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: (_echec || c == null || !c.value.isInitialized)
          ? Stack(fit: StackFit.expand, children: [
              Image.asset(widget.def.photo, fit: BoxFit.cover),
              const ColoredBox(color: Color(0x66000000)),
              Center(
                  child: Icon(Icons.play_arrow, color: C.voltTexte, size: 56)),
            ])
          : GestureDetector(
              onTap: () =>
                  setState(() => c.value.isPlaying ? c.pause() : c.play()),
              child: VideoPlayer(c),
            ),
    );
  }
}

// ---------- Séance en direct : un instrument, pas une affiche ----------
class SeanceLive extends StatefulWidget {
  const SeanceLive(
      {super.key,
      required this.seance,
      this.debut,
      this.onMinimiser,
      this.onTerminer,
      this.onAbandonner});
  final Seance seance;
  final DateTime? debut;
  final VoidCallback? onMinimiser;
  final Future<void> Function()? onTerminer;
  final VoidCallback? onAbandonner;
  @override
  State<SeanceLive> createState() => _SeanceLiveState();
}

class _SeanceLiveState extends State<SeanceLive> {
  Timer? _timer;
  DateTime? _finRepos; // horodatage : juste même en arrière-plan
  int reposTotal = 90;
  late final DateTime _debut = widget.debut ?? DateTime.now();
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
    TimerRepos.lancer(secondes);
    _finRepos = TimerRepos.fin.value;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (!mounted) return;
      setState(() {});
      if (reposRestant == 0) _timer?.cancel();
      // TODO mobile : notification + vibration (WorkoutTimerService Kotlin).
    });
    setState(() {});
  }


  /// Cocher une série (échauffement compris) ouvre le choix du repos
  /// (Arsene, 2026-12-19) : défaut, presets configurés, Perso ou sans
  /// repos. Le choix lance la bulle. Désactivable en Réglages.
  Future<void> _apresSerieCochee() async {
    if (!ReglagesRepos.choixAvantLancement) {
      _lancerRepos(ReglagesRepos.defaut);
      return;
    }
    final choix = await showModalBottomSheet<Object>(
      context: context,
      sheetAnimationStyle: styleFeuille,
      backgroundColor: C.surface,
      builder: (context) {
        Widget bouton(Key cle, String label, Object valeur,
                {bool accent = false}) =>
            SizedBox(
              height: 64,
              child: accent
                  ? FilledButton(
                      key: cle,
                      style: FilledButton.styleFrom(
                          backgroundColor: C.volt, foregroundColor: C.noirSurVolt),
                      onPressed: () => Navigator.pop(context, valeur),
                      child: Text(label,
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w900)))
                  : OutlinedButton(
                      key: cle,
                      style: OutlinedButton.styleFrom(
                          foregroundColor: C.blanc,
                          side: BorderSide(color: C.ligne)),
                      onPressed: () => Navigator.pop(context, valeur),
                      child: Text(label,
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w800))),
            );
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(tr('REPOS APRÈS LA SÉRIE'), style: _label),
            const SizedBox(height: 16),
            bouton(const Key('choix-repos-defaut'),
                '${fmtDuree(ReglagesRepos.defaut)} · ${tr('Défaut')}',
                ReglagesRepos.defaut,
                accent: true),
            const SizedBox(height: 10),
            Row(children: [
              for (var i = 0; i < ReglagesRepos.presets.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(
                    child: bouton(Key('choix-repos-preset-$i'),
                        fmtDuree(ReglagesRepos.presets[i]),
                        ReglagesRepos.presets[i])),
              ],
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                  child: bouton(const Key('choix-repos-perso'),
                      tr('Perso'), 'perso')),
              const SizedBox(width: 10),
              Expanded(
                  child: bouton(const Key('choix-repos-sans'),
                      tr('Sans repos'), 'sans')),
            ]),
          ]),
        );
      },
    );
    if (!mounted || choix == null || choix == 'sans') return;
    if (choix == 'perso') {
      final sec =
          await choisirDuree(context, ReglagesRepos.defaut, 'Repos personnalisé');
      if (sec != null && mounted) _lancerRepos(sec);
    } else if (choix is int) {
      _lancerRepos(choix);
    }
  }

  /// Terminer la séance demande toujours confirmation (Arsene,
  /// 2026-12-18) : résumé durée/exercices/séries, annuler ne perd rien.
  Future<void> _confirmerTerminer() async {
    final exos = widget.seance.exercices.length;
    final seriesFaites = widget.seance.exercices
        .expand((e) => e.series)
        .where((x) => x.faite && !x.echauffement)
        .length;
    final seriesTotal = widget.seance.exercices
        .expand((e) => e.series)
        .where((x) => !x.echauffement)
        .length;
    final ok = await dialogueMuscu<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: C.surface,
        title: Text(tr('Terminer la séance ?'),
            style: TextStyle(color: C.blanc, fontWeight: FontWeight.w800)),
        content: Text(
            tr('${widget.seance.titre} · $_duree\n'
                '$exos exercices · $seriesFaites/$seriesTotal séries faites\n\n'
                'La séance sera enregistrée. Tu peux aussi annuler et '
                'continuer sans rien perdre.'),
            style: TextStyle(color: C.gris, height: 1.45)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('ANNULER'),
                style: TextStyle(color: C.gris, fontWeight: FontWeight.w800)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: C.volt, foregroundColor: C.noirSurVolt),
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('TERMINER ET ENREGISTRER'),
                style: TextStyle(fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await TimerRepos.arreter();
      if (!mounted) return;
      if (widget.onTerminer != null) {
        await widget.onTerminer!();
      } else {
        Navigator.pop(context, true);
      }
    }
  }

  /// Abandon explicite uniquement : naviguer ne ferme jamais la séance.
  Future<void> _confirmerAbandonner() async {
    final ok = await dialogueMuscu<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: C.surface,
        title: Text(tr('Abandonner la séance ?'),
            style: TextStyle(color: C.blanc, fontWeight: FontWeight.w800)),
        content: Text(
            tr('La séance en cours sera abandonnée sans être enregistrée.'),
            style: TextStyle(color: C.gris, height: 1.45)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('ANNULER'),
                style: TextStyle(color: C.gris, fontWeight: FontWeight.w800)),
          ),
          FilledButton(
            key: const Key('confirmer-abandon-seance'),
            style: FilledButton.styleFrom(
                backgroundColor: C.volt, foregroundColor: C.noirSurVolt),
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('ABANDONNER'),
                style: const TextStyle(fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await TimerRepos.arreter();
      if (!mounted) return;
      if (widget.onAbandonner != null) {
        widget.onAbandonner!();
      } else {
        Navigator.pop(context, false);
      }
    }
  }

  /// Saisie directe du nombre de reps (tap sur le chiffre), en plus
  /// des steppers - / + de chaque série.
  Future<void> _modifierReps(Serie serie) async {
    final controleur = TextEditingController(text: '${serie.reps}');
    final valeur = await dialogueMuscu<int>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: C.surface,
        title: Text(tr('Nombre de répétitions'),
            style: TextStyle(color: C.blanc, fontWeight: FontWeight.w800)),
        content: TextField(
          key: const Key('champ-reps'),
          controller: controleur,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: TextStyle(color: C.blanc, fontSize: 22),
          decoration: InputDecoration(
            labelText: tr('REPS'),
            labelStyle: TextStyle(color: C.gris),
            enabledBorder:
                UnderlineInputBorder(borderSide: BorderSide(color: C.ligne)),
            focusedBorder:
                UnderlineInputBorder(borderSide: BorderSide(color: C.volt)),
          ),
          onSubmitted: (v) =>
              Navigator.pop(context, int.tryParse(v) ?? serie.reps),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('ANNULER'),
                style: TextStyle(color: C.gris, fontWeight: FontWeight.w800)),
          ),
          FilledButton(
            key: const Key('valider-reps'),
            style: FilledButton.styleFrom(
                backgroundColor: C.volt, foregroundColor: C.noirSurVolt),
            onPressed: () => Navigator.pop(
                context, int.tryParse(controleur.text) ?? serie.reps),
            child: Text(tr('VALIDER'),
                style: const TextStyle(fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
    // Laisser l'animation de sortie du dialogue se terminer.
    Future<void>.delayed(
        const Duration(milliseconds: 400), controleur.dispose);
    if (valeur != null && mounted) {
      setState(() => serie.reps = valeur.clamp(1, 999));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _chrono?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    PaletteMuscu.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          key: const Key('minimiser-seance'),
          tooltip: tr('Réduire la séance'),
          icon: const Icon(Icons.keyboard_arrow_down),
          onPressed: widget.onMinimiser ??
              () => Navigator.maybePop(context),
        ),
        title: Text(tr(widget.seance.titre).toUpperCase(),
            style: const TextStyle(
                fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: .5)),
        actions: [
          Center(
            child: Text(_duree,
                style: TextStyle(
                    color: C.gris,
                    fontSize: 15,
                    fontFeatures: [FontFeature.tabularFigures()])),
          ),
          TextButton(
            onPressed: _confirmerTerminer,
            child: Text(tr('TERMINER'),
                style: TextStyle(
                    color: C.voltTexte,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .5)),
          ),
          PopupMenuButton<String>(
            key: const Key('menu-seance'),
            color: C.surface,
            icon: Icon(Icons.more_vert, color: C.gris),
            onSelected: (v) {
              if (v == 'abandonner') _confirmerAbandonner();
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                key: const Key('abandonner-seance'),
                value: 'abandonner',
                child: Text(tr('Abandonner la séance'),
                    style: TextStyle(color: C.blanc)),
              ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 110),
        children: [
          for (var i = 0; i < widget.seance.exercices.length; i++)
            EntreeAnimee(
                delaiMs: (i > 4 ? 4 : i) * 60,
                dy: 16,
                child: _blocExercice(widget.seance.exercices[i], i)),
        ],
      ),
      // Repos : barre de presets. Dès qu'on lance (défaut/preset/perso
      // ou série terminée), le chrono passe automatiquement en bulle
      // flottante — pas de bouton « Bulle » séparé.
      bottomSheet: Container(color: C.noir, child: _barrePresets()),
    );
  }

  Widget _barrePresets() {
    Widget bouton(String label, VoidCallback onTap, {bool accent = false}) =>
        Expanded(
            child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
                foregroundColor: accent ? C.noirSurVolt : C.blanc,
                backgroundColor: accent ? C.volt : Colors.transparent,
                side: BorderSide(color: accent ? C.voltTexte : C.ligne),
                padding: const EdgeInsets.symmetric(vertical: 12)),
            onPressed: onTap,
            child: Text(label,
                style:
                    const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
          ),
        ));
    return Padding(
      padding: const EdgeInsets.fromLTRB(17, 10, 17, 10),
      child: Row(children: [
        bouton(fmtDuree(ReglagesRepos.defaut),
            () => _lancerRepos(ReglagesRepos.defaut),
            accent: true),
        for (final preset in ReglagesRepos.presets)
          bouton(fmtDuree(preset), () => _lancerRepos(preset)),
        bouton(tr('Perso'), () async {
          final sec = await choisirDuree(
              context, ReglagesRepos.defaut, 'Repos personnalisé');
          if (sec != null && mounted) _lancerRepos(sec);
        }),
      ]),
    );
  }

  Widget _blocExercice(ExerciceSeance ex, int exIndex) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 26, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: Text(tr(ex.def.nom),
                    style: TextStyle(
                        color: C.blanc,
                        fontSize: 19,
                        fontWeight: FontWeight.w800)),
              ),
              IconButton(
                icon: Icon(ex.favori ? Icons.star : Icons.star_border,
                    color: ex.favori ? C.voltTexte : C.grisFonce, size: 20),
                onPressed: () => setState(() => ex.favori = !ex.favori),
              ),
            ],
          ),
        ),
        // En-tête du tableau, façon Hevy/Strong.
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              SizedBox(width: 40, child: Text(tr('SÉRIE'), style: _label)),
              Expanded(child: Text(tr('PRÉCÉDENT'), style: _label)),
              SizedBox(width: 82, child: Text(tr('KG'), style: _label)),
              SizedBox(
                  width: 82,
                  child: Text(tr('REPS'),
                      textAlign: TextAlign.center, style: _label)),
              SizedBox(width: 36),
            ],
          ),
        ),
        const SizedBox(height: 6),
        for (var i = 0; i < ex.series.length; i++)
          _ligneSerie(ex, exIndex, i),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: TextButton(
            onPressed: () => setState(() => ex.series.add(Serie(
                    reps: ex.series.lastOrNull?.reps ?? 10,
                    poids: ex.series.lastOrNull?.poids ?? 20))),
            style: TextButton.styleFrom(
                foregroundColor: C.gris, padding: EdgeInsets.zero),
            child: Text(tr('+ AJOUTER UNE SÉRIE'),
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .8)),
          ),
        ),
      ],
    );
  }

  Widget _ligneSerie(ExerciceSeance ex, int exIndex, int i) {
    final s = ex.series[i];
    final num = s.echauffement ? tr('É') : '$i';
    return Container(
      color: s.faite ? C.surface : Colors.transparent,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 40,
            child: Text(num,
                style: TextStyle(
                    color: s.echauffement ? C.grisFonce : C.blanc,
                    fontSize: 16,
                    fontWeight: FontWeight.w700)),
          ),
          Expanded(
            child: Text(s.echauffement ? '—' : '60 × 10',
                style: TextStyle(
                    color: C.grisFonce,
                    fontSize: 15,
                    fontFeatures: [FontFeature.tabularFigures()])),
          ),
          SizedBox(
            width: 82,
            child: Row(
              children: [
                _pas(Icons.remove,
                    () => setState(() => s.poids = math.max(0, s.poids - 2.5))),
                Expanded(
                  child: Text(s.poids.toStringAsFixed(s.poids % 1 == 0 ? 0 : 1),
                      textAlign: TextAlign.center,
                      style: TextStyle(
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
            width: 82,
            child: Row(
              children: [
                _pas(
                  Icons.remove,
                  () => setState(
                      () => s.reps = math.max(1, s.reps - 1)),
                  cle: Key('reps-moins-$exIndex-$i'),
                  label: tr('Diminuer les répétitions'),
                ),
                Expanded(
                  child: Semantics(
                    button: true,
                    label: tr('Modifier les répétitions'),
                    child: GestureDetector(
                      key: Key('reps-valeur-$exIndex-$i'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _modifierReps(s),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Text('${s.reps}',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: C.blanc,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                decoration: TextDecoration.underline,
                                decorationColor: C.grisFonce,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ])),
                      ),
                    ),
                  ),
                ),
                _pas(
                  Icons.add,
                  () => setState(
                      () => s.reps = math.min(999, s.reps + 1)),
                  cle: Key('reps-plus-$exIndex-$i'),
                  label: tr('Augmenter les répétitions'),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 36,
            child: GestureDetector(
              key: Key('serie-check-$exIndex-$i'),
              onTap: () {
                setState(() => s.faite = !s.faite);
                // Echauffement compris : cocher ouvre le choix du repos,
                // puis le choix lance la bulle (ou direct si réglage off).
                if (s.faite) _apresSerieCochee();
              },
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: s.faite ? C.volt : Colors.transparent,
                  border:
                      Border.all(color: s.faite ? C.volt : C.ligne, width: 1.5),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Icon(Icons.check,
                    size: 20, color: s.faite ? C.noirSurVolt : C.grisFonce),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pas(IconData icone, VoidCallback onTap,
          {Key? cle, String? label}) =>
      Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          key: cle,
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            width: 24,
            height: 36,
            child: Icon(icone, color: C.grisFonce, size: 18),
          ),
        ),
      );
}

// ---------- Calendrier ----------
class Calendrier extends StatefulWidget {
  const Calendrier(
      {super.key,
      required this.seances,
      required this.onNouvelle,
      required this.onChangerJour,
      required this.onAssignerJour,
      required this.onLancerSuggestion,
      required this.onAjouterSuggestion,
      required this.onReglages});
  final List<Seance> seances;

  /// Jour de semaine (1=lundi) sélectionné dans la grille.
  final void Function(int jourSemaine) onNouvelle;
  final void Function(String titre, int jourSource) onChangerJour;
  final void Function(int jourCible) onAssignerJour;
  final VoidCallback onReglages;
  final void Function(SuggestionSeance) onLancerSuggestion;
  final void Function(SuggestionSeance) onAjouterSuggestion;
  @override
  State<Calendrier> createState() => _CalendrierState();
}

class _CalendrierState extends State<Calendrier> {
  int _jourSelectionne = DateTime.now().day;

  @override
  Widget build(BuildContext context) {
    PaletteMuscu.of(context);
    final now = DateTime.now();
    const mois = [
      'JANVIER',
      'FÉVRIER',
      'MARS',
      'AVRIL',
      'MAI.',
      'JUIN.',
      'JUILLET',
      'AOÛT',
      'SEPTEMBRE',
      'OCTOBRE',
      'NOVEMBRE',
      'DÉCEMBRE'
    ];
    final premier = DateTime(now.year, now.month, 1);
    final jours = DateTime(now.year, now.month + 1, 0).day;
    final decalage = premier.weekday - 1;
    final joursSeance = widget.seances
        .where((s) => s.date.year == now.year && s.date.month == now.month)
        .map((s) => s.date.day)
        .toSet();
    final jourSemaineSelectionne =
        DateTime(now.year, now.month, _jourSelectionne).weekday;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
      children: [
        Row(children: [
          Expanded(
            child: Text(tr('CALENDRIER'),
                style: TextStyle(
                    color: C.blanc,
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -.5)),
          ),
          Transform.translate(
              offset: const Offset(12, 0),
              child: BoutonReglages(onPressed: widget.onReglages)),
        ]),
        const SizedBox(height: 4),
        Text(
            tr('${mois[now.month - 1]} ${now.year} · ${joursSeance.length} séances'),
            style: TextStyle(color: C.gris, fontSize: 13)),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: OutlinedButton.icon(
            key: const Key('calendrier-nouvelle'),
            onPressed: () => widget.onNouvelle(jourSemaineSelectionne),
            icon: const Icon(Icons.add, size: 20),
            label: Text(
                '${tr('NOUVELLE SÉANCE')} · ${tr(joursCourts[jourSemaineSelectionne - 1])}'),
            style: OutlinedButton.styleFrom(
              foregroundColor: C.voltTexte,
              side: BorderSide(color: C.voltTexte, width: 1.4),
              shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(4))),
              textStyle: const TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w800, letterSpacing: .4),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: OutlinedButton.icon(
            onPressed: () => Navigator.push(
              context,
              RouteMuscu(
                  builder: (_) => SuggestionsPage(
                      onLancer: widget.onLancerSuggestion,
                      onAjouter: widget.onAjouterSuggestion)),
            ),
            icon: const Icon(Icons.bolt, size: 20),
            label: Text(tr('SUGGESTIONS DE SÉANCES')),
            style: OutlinedButton.styleFrom(
              foregroundColor: C.blanc,
              side: BorderSide(color: C.ligne, width: 1.2),
              shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(4))),
              textStyle:
                  const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
          ),
        ),
        const SizedBox(height: 26),
        Row(
          children: [
            for (final j in joursCourts)
              Expanded(
                  child:
                      Text(tr(j), textAlign: TextAlign.center, style: _label)),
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
            final date = DateTime(now.year, now.month, jour);
            final actif = joursSeance.contains(jour);
            // Jour récurrent de la semaine type : bordure volt,
            // même sans occurrence datée ce mois-ci.
            final recurrent = joursPreferes.containsKey(date.weekday);
            final aujourdhui = jour == now.day;
            final selectionne = jour == _jourSelectionne;
            return Semantics(
              button: true,
              selected: selectionne,
              label:
                  '${tr(joursLongs[date.weekday - 1])} $jour${joursPreferes[date.weekday] == null ? '' : ' · ${joursPreferes[date.weekday]}'}',
              child: InkWell(
                key: Key('calendrier-jour-$jour'),
                onTap: () => setState(() => _jourSelectionne = jour),
                child: Container(
                  decoration: BoxDecoration(
                    color: actif ? C.volt : Colors.transparent,
                    border: Border.all(
                        color: selectionne
                            ? C.blanc
                            : recurrent && !actif
                                ? C.voltTexte
                                : aujourdhui && !actif
                                    ? C.blanc
                                    : C.ligne,
                        width: selectionne || recurrent ? 1.6 : 1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(tr('$jour'),
                          style: TextStyle(
                              color: actif ? C.noirSurVolt : C.blanc,
                              fontSize: 15,
                              fontWeight:
                                  actif ? FontWeight.w800 : FontWeight.w500)),
                      if (recurrent && !actif)
                        Container(
                          width: 5,
                          height: 5,
                          margin: const EdgeInsets.only(top: 2),
                          decoration: BoxDecoration(
                              color: C.voltTexte, shape: BoxShape.circle),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 28),
        Text(tr('SEMAINE TYPE'), style: _label),
        const SizedBox(height: 6),
        for (var i = 1; i <= 7; i++)
          ListTile(
            key: Key('semaine-jour-$i'),
            contentPadding: EdgeInsets.zero,
            minTileHeight: 52,
            title: Text(tr(joursLongs[i - 1]),
                style: TextStyle(
                    color: C.gris,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2)),
            subtitle: Text(
                joursPreferes[i] == null
                    ? tr('Repos')
                    : tr(joursPreferes[i]!).toUpperCase(),
                style: TextStyle(
                    color:
                        joursPreferes[i] == null ? C.grisFonce : C.blanc,
                    fontSize: 16,
                    fontWeight: FontWeight.w800)),
            trailing: Icon(
                joursPreferes[i] == null
                    ? Icons.add
                    : Icons.calendar_month_outlined,
                color: C.gris,
                size: 20),
            onTap: () => joursPreferes[i] == null
                ? widget.onAssignerJour(i)
                : widget.onChangerJour(joursPreferes[i]!, i),
          ),
        const SizedBox(height: 20),
        Text(tr('MES SÉANCES'), style: _label),
        const SizedBox(height: 6),
        for (final s in widget.seances)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(children: [
              Expanded(
                child: Text(tr(s.titre).toUpperCase(),
                    style: TextStyle(
                        color: C.blanc, fontWeight: FontWeight.w800)),
              ),
              Text(
                  tr('${s.date.day}/${s.date.month} · ${s.exercices.length} ex.'),
                  style: TextStyle(color: C.gris, fontSize: 13)),
            ]),
          ),
      ],
    );
  }
}

// ---------- Stats ----------
class Stats extends StatelessWidget {
  const Stats({super.key, required this.seances, required this.onReglages});
  final List<Seance> seances;
  final VoidCallback onReglages;
  @override
  Widget build(BuildContext context) {
    PaletteMuscu.of(context);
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
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
      children: [
        Row(children: [
          Expanded(
            child: Text(tr('STATS'),
                style: TextStyle(
                    color: C.blanc,
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -.5)),
          ),
          Transform.translate(
              offset: const Offset(12, 0),
              child: BoutonReglages(onPressed: onReglages)),
        ]),
        const SizedBox(height: 26),
        Row(
          children: [
            _chiffre('${seances.length}', 'SÉANCES'),
            _chiffre('$minutes', 'MINUTES'),
            _chiffre('${seances.fold(0, (a, s) => a + s.exercices.length)}',
                'EXERCICES'),
          ],
        ),
        const SizedBox(height: 36),
        Text(tr('RÉPARTITION MUSCULAIRE'), style: _label),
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
                    Text(tr(e.key),
                        style: TextStyle(
                            color: C.blanc,
                            fontSize: 14,
                            fontWeight: FontWeight.w600)),
                    Text(tr('${e.value}'),
                        style: TextStyle(
                            color: C.gris,
                            fontFeatures: [FontFeature.tabularFigures()])),
                  ],
                ),
                const SizedBox(height: 7),
                LinearProgressIndicator(
                  value: e.value / maxV,
                  minHeight: 4,
                  color: C.voltTexte,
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
            Text(tr(valeur),
                style: TextStyle(
                    color: C.blanc,
                    fontSize: 40,
                    fontWeight: FontWeight.w900,
                    height: 1,
                    fontFeatures: [FontFeature.tabularFigures()])),
            const SizedBox(height: 6),
            Text(tr(label), style: _label),
          ],
        ),
      );
}

// ---------- Réglages (page depuis l'engrenage en haut) ----------
class Parametres extends StatefulWidget {
  const Parametres({super.key, this.onExporter, this.onImporter});
  final String Function()? onExporter;
  final Future<void> Function(ResultatImport, bool remplacer)? onImporter;
  @override
  State<Parametres> createState() => _ParametresState();
}

class _ParametresState extends State<Parametres> {
  Widget _ligne(
      String titre, String sousTitre, int valeur, ValueChanged<int> onChange) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      minTileHeight: 56,
      title: Text(tr(titre),
          style: TextStyle(
              color: C.blanc, fontSize: 16, fontWeight: FontWeight.w700)),
      subtitle: Text(tr(sousTitre),
          style: TextStyle(color: C.gris, fontSize: 13)),
      trailing: Text(fmtDuree(valeur),
          style: TextStyle(
              color: C.voltTexte,
              fontSize: 22,
              fontWeight: FontWeight.w900,
              fontFeatures: [FontFeature.tabularFigures()])),
      onTap: () async {
        final sec = await choisirDuree(context, valeur, titre);
        if (sec != null) {
          setState(() => onChange(sec));
          await ReglagesRepos.sauver();
        }
      },
    );
  }

  /// Sélecteur de langue sobre : feuille basse, lignes discrètes
  /// avec coche sur la langue courante (Arsene, 2026-12-18).
  Future<void> _choisirLangue() async {
    await showModalBottomSheet<void>(
      context: context,
      sheetAnimationStyle: styleFeuille,
      backgroundColor: C.surface,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(tr('LANGUE'), style: _label),
            ),
            const SizedBox(height: 8),
            for (final e in Langue.disponibles.entries)
              Semantics(
                button: true,
                selected: Langue.code.value == e.key,
                label: e.value,
                child: ListTile(
                  key: Key('langue-${e.key}'),
                  contentPadding: EdgeInsets.zero,
                  minTileHeight: 52,
                  title: Text(e.value,
                      style: TextStyle(
                          color: Langue.code.value == e.key ? C.blanc : C.gris,
                          fontSize: 16,
                          fontWeight: Langue.code.value == e.key
                              ? FontWeight.w800
                              : FontWeight.w600)),
                  trailing: Langue.code.value == e.key
                      ? Icon(Icons.check, size: 18, color: C.voltTexte)
                      : Text(e.key.toUpperCase(),
                          style: TextStyle(
                              color: C.grisFonce,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.4)),
                  onTap: () async {
                    await Langue.choisir(e.key);
                    if (context.mounted) Navigator.pop(context);
                  },
                ),
              ),
          ]),
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  String get _libelleTheme => switch (ThemeMuscu.mode.value) {
        ThemeMode.system => tr('Système'),
        ThemeMode.dark => tr('Sombre'),
        ThemeMode.light => tr('Clair'),
      };

  /// Sélecteur de thème (Arsene, 2026-12-19) : Système / Sombre /
  /// Clair, appliqué immédiatement et persisté.
  Future<void> _choisirTheme() async {
    await showModalBottomSheet<void>(
      context: context,
      sheetAnimationStyle: styleFeuille,
      backgroundColor: C.surface,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(tr('THÈME'), style: _label),
            ),
            const SizedBox(height: 8),
            for (final (mode, libelle, cle, icone) in [
              (ThemeMode.system, 'Système', 'theme-system',
                  Icons.brightness_auto_outlined),
              (ThemeMode.dark, 'Sombre', 'theme-dark',
                  Icons.dark_mode_outlined),
              (ThemeMode.light, 'Clair', 'theme-light',
                  Icons.light_mode_outlined),
            ])
              Semantics(
                button: true,
                selected: ThemeMuscu.mode.value == mode,
                label: tr(libelle),
                child: ListTile(
                  key: Key(cle),
                  contentPadding: EdgeInsets.zero,
                  minTileHeight: 52,
                  leading: Icon(icone,
                      size: 20,
                      color: ThemeMuscu.mode.value == mode
                          ? C.voltTexte
                          : C.gris),
                  title: Text(tr(libelle),
                      style: TextStyle(
                          color: ThemeMuscu.mode.value == mode
                              ? C.blanc
                              : C.gris,
                          fontSize: 16,
                          fontWeight: ThemeMuscu.mode.value == mode
                              ? FontWeight.w800
                              : FontWeight.w600)),
                  trailing: ThemeMuscu.mode.value == mode
                      ? Icon(Icons.check, size: 18, color: C.voltTexte)
                      : null,
                  onTap: () async {
                    await ThemeMuscu.choisir(mode);
                    if (context.mounted) Navigator.pop(context);
                  },
                ),
              ),
          ]),
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _exporter() async {
    final json = widget.onExporter?.call();
    if (json == null) return;
    final nom =
        'muscuapp-export-${DateTime.now().toIso8601String().substring(0, 10)}.json';
    await Share.shareXFiles(
      [
        XFile.fromData(utf8.encode(json),
            name: nom, mimeType: 'application/json')
      ],
      subject: nom,
    );
  }

  Future<void> _importer() async {
    final fichier = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (fichier == null || !mounted) return;
    ResultatImport resultat;
    try {
      final octets = await fichier.xFile.readAsBytes();
      resultat = analyserSauvegarde(utf8.decode(octets));
    } on FormatException catch (e) {
      if (!mounted) return;
      await dialogueMuscu<void>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: C.surface,
          title: Text(tr('Import impossible'),
              style:
                  TextStyle(color: C.blanc, fontWeight: FontWeight.w900)),
          content: Text(e.message,
              style: TextStyle(color: C.gris, height: 1.45)),
          actions: [
            FilledButton(
                onPressed: () => Navigator.pop(context),
                style: FilledButton.styleFrom(
                    backgroundColor: C.volt, foregroundColor: C.noirSurVolt),
                child: Text(tr('COMPRIS'),
                    style: const TextStyle(fontWeight: FontWeight.w900))),
          ],
        ),
      );
      return;
    }
    if (!mounted) return;
    const joursLongs = [
      'lundi',
      'mardi',
      'mercredi',
      'jeudi',
      'vendredi',
      'samedi',
      'dimanche'
    ];
    final mode = await dialogueMuscu<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: C.surface,
        title: Text(tr('Importer ce programme ?'),
            style:
                TextStyle(color: C.blanc, fontWeight: FontWeight.w900)),
        content: SingleChildScrollView(
          child: Text(
              '${resultat.source}\n'
              '${resultat.seances.length} ${tr('séances')} : '
              '${resultat.seances.map((x) => x.titre).join(', ')}\n'
              '${resultat.seances.fold(0, (a, x) => a + x.exercices.length)} '
              '${tr('exercices')}'
              '${resultat.jours.isEmpty ? '' : '\n${resultat.jours.entries.map((e) => '${tr(joursLongs[e.key - 1])} : ${e.value}').join('\n')}'}'
              '${resultat.avertissements.isEmpty ? '' : '\n\n${resultat.avertissements.join('\n')}'}'
              '\n\n${tr('Remplacer écrase ton programme actuel. Ajouter le conserve et met les séances importées en plus.')}',
              style: TextStyle(color: C.gris, height: 1.45)),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(tr('ANNULER'),
                  style: TextStyle(
                      color: C.gris, fontWeight: FontWeight.w800))),
          TextButton(
              key: const Key('import-ajouter'),
              onPressed: () => Navigator.pop(context, 'ajouter'),
              child: Text(tr('AJOUTER'),
                  style: TextStyle(
                      color: C.blanc, fontWeight: FontWeight.w800))),
          FilledButton(
              key: const Key('import-remplacer'),
              onPressed: () => Navigator.pop(context, 'remplacer'),
              style: FilledButton.styleFrom(
                  backgroundColor: C.volt, foregroundColor: C.noirSurVolt),
              child: Text(tr('REMPLACER'),
                  style: const TextStyle(fontWeight: FontWeight.w900))),
        ],
      ),
    );
    if (mode == null || !mounted) return;
    await widget.onImporter?.call(resultat, mode == 'remplacer');
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      backgroundColor: C.surface,
      content: Text(tr('${resultat.seances.length} séances importées.'),
          style: TextStyle(color: C.blanc)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    PaletteMuscu.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(0, 8, 0, 32),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 20, 0),
              child: Row(children: [
                IconButton(
                  key: const Key('retour-reglages'),
                  onPressed: () => Navigator.pop(context),
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  icon: Icon(Icons.arrow_back, color: C.blanc),
                  constraints:
                      const BoxConstraints(minWidth: 48, minHeight: 48),
                ),
                Expanded(
                  child: Text(tr('RÉGLAGES'),
                      style: TextStyle(
                          color: C.blanc,
                          fontSize: 32,
                          fontWeight: FontWeight.w900)),
                ),
              ]),
            ),
            const SizedBox(height: 14),
            // Langue discrète : une seule ligne « Langue — Français › »,
            // le choix se fait dans la feuille basse ci-dessus.
            Semantics(
              button: true,
              label:
                  '${tr('Langue')} — ${Langue.disponibles[Langue.code.value]}',
              child: ListTile(
                key: const Key('ligne-langue'),
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                minTileHeight: 56,
                title: Text(tr('Langue'),
                    style: TextStyle(
                        color: C.blanc,
                        fontSize: 16,
                        fontWeight: FontWeight.w700)),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(Langue.disponibles[Langue.code.value] ?? '',
                      style: TextStyle(color: C.gris, fontSize: 15)),
                  const SizedBox(width: 4),
                  Icon(Icons.chevron_right, size: 20, color: C.grisFonce),
                ]),
                onTap: _choisirLangue,
              ),
            ),
            const Divider(indent: 20, endIndent: 20),
            Semantics(
              button: true,
              label: '${tr('Thème')} — $_libelleTheme',
              child: ListTile(
                key: const Key('ligne-theme'),
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                minTileHeight: 56,
                title: Text(tr('Thème'),
                    style: TextStyle(
                        color: C.blanc,
                        fontSize: 16,
                        fontWeight: FontWeight.w700)),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(_libelleTheme,
                      style: TextStyle(color: C.gris, fontSize: 15)),
                  const SizedBox(width: 4),
                  Icon(Icons.chevron_right, size: 20, color: C.grisFonce),
                ]),
                onTap: _choisirTheme,
              ),
            ),
            const Divider(indent: 20, endIndent: 20),
            const SizedBox(height: 18),
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(tr('TIMER DE REPOS'), style: _label)),
            const SizedBox(height: 8),
            SwitchListTile(
              key: const Key('reglage-choix-repos'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              minTileHeight: 56,
              activeThumbColor: C.volt,
              title: Text(tr('Choisir le repos après chaque série'),
                  style: TextStyle(
                      color: C.blanc,
                      fontSize: 16,
                      fontWeight: FontWeight.w700)),
              subtitle: Text(
                  tr('Fenêtre défaut / presets / perso, sinon lancement direct'),
                  style: TextStyle(color: C.gris, fontSize: 13)),
              value: ReglagesRepos.choixAvantLancement,
              onChanged: (v) => setState(() {
                ReglagesRepos.choixAvantLancement = v;
                ReglagesRepos.sauver();
              }),
            ),
            const Divider(indent: 20, endIndent: 20),
            _ligne(
                'Temps par défaut',
                'Repos proposé en premier (1:30 d\'origine)',
                ReglagesRepos.defaut,
                (v) => ReglagesRepos.defaut = v),
            const Divider(),
            for (var i = 0; i < ReglagesRepos.presets.length; i++)
              _ligne(
                  'Preset ${i + 1}',
                  'Bouton rapide pendant la séance',
                  ReglagesRepos.presets[i],
                  (v) => ReglagesRepos.presets[i] = v),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: Text(
                  tr('Dès que tu lances un repos, le chrono passe '
                      'automatiquement en bulle flottante. En arrière-plan sur '
                      'Android, il reste visible en notification avec compte à '
                      'rebours. Autorise les notifications quand l\'app le '
                      'demande.'),
                  style: TextStyle(
                      color: C.gris, fontSize: 13, height: 1.45)),
            ),
            const SizedBox(height: 8),
            for (final (cible, titre, sousTitre, icone) in [
              ('notifications', 'Notifications du chrono',
                  'Autoriser les notifications MuscuApp', Icons.notifications_outlined),
              ('promoted', 'Hyper Island / Live Updates',
                  'Activer les mises à jour en direct du chrono', Icons.bolt_outlined),
              ('overlay', 'Bulle par-dessus les applis',
                  'Afficher la bulle flottante hors de MuscuApp', Icons.bubble_chart_outlined),
              ('battery', 'Batterie et démarrage Xiaomi',
                  'Sans restriction, démarrage automatique activé', Icons.battery_charging_full_outlined),
            ])
              ListTile(
                key: Key('reglage-$cible'),
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                minTileHeight: 56,
                leading: Icon(icone, color: C.voltTexte, size: 20),
                title: Text(tr(titre),
                    style: TextStyle(
                        color: C.blanc, fontSize: 15, fontWeight: FontWeight.w700)),
                subtitle: Text(tr(sousTitre),
                    style: TextStyle(color: C.gris, fontSize: 13)),
                trailing: Icon(Icons.chevron_right, size: 20, color: C.grisFonce),
                onTap: () => TimerRepos.ouvrirReglages(cible),
              ),
            const SizedBox(height: 28),
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(tr('MES PROGRAMMES (JSON)'), style: _label)),
            const SizedBox(height: 8),
            ListTile(
              key: const Key('exporter-json'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              minTileHeight: 56,
              leading: Icon(Icons.ios_share, color: C.voltTexte, size: 20),
              title: Text(tr('Exporter mes programmes'),
                  style: TextStyle(
                      color: C.blanc,
                      fontSize: 16,
                      fontWeight: FontWeight.w700)),
              subtitle: Text(
                  tr('Fichier .json partageable : séances, exercices, séries, charges, jours.'),
                  style: TextStyle(color: C.gris, fontSize: 13)),
              onTap: _exporter,
            ),
            const Divider(indent: 20, endIndent: 20),
            ListTile(
              key: const Key('importer-json'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              minTileHeight: 56,
              leading: Icon(Icons.file_download_outlined,
                  color: C.voltTexte, size: 20),
              title: Text(tr('Importer un programme'),
                  style: TextStyle(
                      color: C.blanc,
                      fontSize: 16,
                      fontWeight: FontWeight.w700)),
              subtitle: Text(
                  tr('Backup de l’ancienne app (v2) ou export MuscuApp .json. Aperçu avant confirmation.'),
                  style: TextStyle(color: C.gris, fontSize: 13)),
              onTap: _importer,
            ),
          ],
        ),
      ),
    );
  }
}
