import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:muscuapp/main.dart';

/// Backup v2 synthétique, même structure exacte que celui de
/// l'ancienne app Kotlin (titres, noms d'exercices, detailedSets
/// avec échauffement en order -1, jours préférés).
const backupV2 = '''
{"exercises":[],"preferredWorkoutIdsByDay":{},
"preferredWorkoutNamesByDay":{"2":"Haut 1","3":"Bas 1","5":"Haut 2","6":"Bas 2"},
"sessions":[],"sets":[],"templateExercises":[],"templates":[],
"templatesLegacy":[],"version":2,"weightUnit":"KG",
"workouts":[
 {"date":1781799278696,"title":"Haut 1","exercises":[
  {"category":"Pectoraux","detailedSets":[
    {"isCompleted":false,"isWarmup":false,"order":0,"reps":12,"weight":25.0},
    {"isCompleted":false,"isWarmup":true,"order":-1,"reps":10,"weight":10.0}],
   "exerciseDefinitionId":"exercise:développé assis","name":"Développé assis ",
   "order":0,"repsCount":12,"setsCount":1,"weight":25.0},
  {"category":"Dos","detailedSets":[
    {"isWarmup":false,"order":0,"reps":10,"weight":52.0}],
   "name":"Tirage horizontale ","order":1,"repsCount":10,"setsCount":1,"weight":52.0}]},
 {"date":1781798580552,"title":"Bas 1","exercises":[
  {"category":"Jambes","detailedSets":[
    {"isWarmup":false,"order":0,"reps":8,"weight":60.0}],
   "name":"Squat","order":0,"repsCount":8,"setsCount":1,"weight":60.0},
  {"category":"Jambes","detailedSets":[
    {"isWarmup":false,"order":0,"reps":12,"weight":40.0}],
   "name":"Presse à cuisse","order":1,"repsCount":12,"setsCount":1,"weight":40.0},
  {"category":"Dos","detailedSets":[
    {"isWarmup":false,"order":0,"reps":15,"weight":20.0}],
   "name":"Trapèzes","order":2,"repsCount":15,"setsCount":1,"weight":20.0}]},
 {"date":1781793637012,"title":"Haut 2","exercises":[
  {"category":"Épaules","detailedSets":[
    {"isWarmup":false,"order":0,"reps":12,"weight":8.0}],
   "name":"Deltoides antérieurs","order":0,"repsCount":12,"setsCount":1,"weight":8.0},
  {"category":"Bras","detailedSets":[
    {"isWarmup":false,"order":0,"reps":10,"weight":14.0}],
   "name":"Curl Hammer poulie","order":1,"repsCount":10,"setsCount":1,"weight":14.0}]}
]}
''';

void main() {
  test('import backup Kotlin v2 : séances, alias, échauffement, jours', () {
    final r = analyserSauvegarde(backupV2);
    expect(r.source, contains('v2'));
    expect(r.seances.map((s) => s.titre), ['Haut 1', 'Bas 1', 'Haut 2']);
    expect(r.jours, {2: 'Haut 1', 3: 'Bas 1', 5: 'Haut 2'});
    final haut1 = r.seances.first;
    expect(haut1.exercices.map((e) => e.def.slug),
        ['seated-chest-press', 'seated-cable-row']);
    // Échauffement (order -1) trié en premier.
    expect(haut1.exercices.first.series.first.echauffement, isTrue);
    expect(haut1.exercices.first.series.first.poids, 10.0);
    expect(haut1.exercices.first.series.last.reps, 12);
    expect(r.seances[1].exercices.map((e) => e.def.slug),
        ['barbell-squat', 'leg-press', 'shrug']);
    expect(r.seances[2].exercices.map((e) => e.def.slug),
        ['front-raise', 'cable-hammer-curl']);
    expect(r.avertissements, isEmpty);
  });

  test('aller-retour export -> import sans perte', () {
    final r1 = analyserSauvegarde(backupV2);
    final json = exporterSauvegarde(r1.seances, r1.jours);
    final decode = jsonDecode(json) as Map<String, dynamic>;
    expect(decode['muscuappFormat'], 1);
    expect(decode['version'], 2); // squelette compatible ancien format
    final r2 = analyserSauvegarde(json);
    expect(r2.seances.length, r1.seances.length);
    expect(r2.jours, r1.jours);
    for (var i = 0; i < r1.seances.length; i++) {
      expect(r2.seances[i].titre, r1.seances[i].titre);
      expect(r2.seances[i].exercices.map((e) => e.def.slug),
          r1.seances[i].exercices.map((e) => e.def.slug));
      for (var j = 0; j < r1.seances[i].exercices.length; j++) {
        expect(
            r2.seances[i].exercices[j].series
                .map((x) => '${x.reps}x${x.poids}/${x.echauffement}'),
            r1.seances[i].exercices[j].series
                .map((x) => '${x.reps}x${x.poids}/${x.echauffement}'));
      }
    }
  });

  test('erreurs claires et conversion livres -> kilos', () {
    expect(() => analyserSauvegarde('pas du json'),
        throwsA(isA<FormatException>()));
    expect(
        () => analyserSauvegarde('{"foo":1}'), throwsA(isA<FormatException>()));
    expect(() => analyserSauvegarde('{"workouts":[]}'),
        throwsA(isA<FormatException>()));
    final lb = analyserSauvegarde(
        '{"version":2,"weightUnit":"LB","workouts":[{"title":"Test",'
        '"exercises":[{"name":"Squat","order":0,"detailedSets":'
        '[{"order":0,"reps":5,"weight":100.0,"isWarmup":false}]}]}]}');
    expect(lb.seances.single.exercices.single.series.single.poids,
        closeTo(45.36, 0.01));
    expect(lb.avertissements.single, contains('livres'));
  });

  test('exercice inconnu : ignoré avec avertissement, pas de crash', () {
    final r = analyserSauvegarde(
        '{"version":2,"weightUnit":"KG","workouts":[{"title":"Test",'
        '"exercises":[{"name":"Machine mystère X2000","order":0,'
        '"detailedSets":[{"order":0,"reps":5,"weight":10.0}]},'
        '{"name":"Squat","order":1,"detailedSets":'
        '[{"order":0,"reps":5,"weight":60.0}]}]}]}');
    expect(r.seances.single.exercices.single.def.slug, 'barbell-squat');
    expect(r.avertissements.single, contains('Machine mystère'));
  });
}
