import 'package:flutter_test/flutter_test.dart';
import 'package:volleyball_scorecard/models/set_rotation.dart';

SetRotation lineup({bool servingA = true}) => SetRotation(
  initialA: [1, 2, 3, 4, 5, 6],
  initialB: [11, 12, 13, 14, 15, 16],
  firstServingA: servingA,
);

void main() {
  test('only the receiving winner rotates clockwise; undo restores server', () {
    final start = lineup();
    final servingWin = start.point(true);
    expect(servingWin.view.a, [1, 2, 3, 4, 5, 6]);
    expect(servingWin.view.serverNumber, 1);
    final receivingWin = servingWin.point(false);
    expect(receivingWin.view.b, [12, 13, 14, 15, 16, 11]);
    expect(receivingWin.view.a, start.view.a);
    expect(receivingWin.view.serverNumber, 12);
    expect(receivingWin.point(false).view.b, receivingWin.view.b);
    expect(receivingWin.undoPoint().toJson(), servingWin.toJson());
    var rotated = start;
    for (var i = 0; i < 6; i++) {
      rotated = rotated.point(false).point(true);
    }
    expect(rotated.view.a, start.view.a);
    expect(rotated.view.b, start.view.b);
  });

  test('regular substitutions follow player identity across rotations', () {
    var r = lineup().point(false).substitute(false, 12, 21);
    expect(r.view.serverNumber, 21);
    expect(r.view.substitutionsB, 1);
    expect(() => r.substitute(false, 21, 22), throwsStateError);
    expect(() => r.substitute(false, 13, 12), throwsStateError);
    r = r.point(true).point(false).substitute(false, 21, 12);
    expect(r.view.b, [13, 14, 15, 16, 11, 12]);
    expect(r.view.substitutionsB, 2);
    expect(() => r.substitute(false, 12, 22), throwsStateError);
    expect(() => r.substitute(false, 13, 21), throwsStateError);
    r = r
        .point(true)
        .substituteMany(false, [(13, 22), (14, 23)])
        .point(true)
        .substituteMany(false, [(22, 13), (23, 14)]);
    expect(r.view.substitutionsB, 6);
    expect(() => r.substitute(false, 15, 24), throwsStateError);
    expect(r.undoChange().view.substitutionsB, 4);
  });

  test(
    'number corrections preserve substitution eligibility and chronological undo',
    () {
      final r = lineup()
          .point(true)
          .substitute(true, 1, 7)
          .correctNumber(true, 7, 8);
      expect(r.view.serverNumber, 8);
      expect(r.view.substitutionsA, 1);
      expect(() => r.undoPoint(), throwsStateError);
      expect(() => r.correctNumber(true, 8, 2), throwsStateError);
      expect(r.point(true).substitute(true, 8, 1).view.substitutionsA, 2);
      final beforeChanges = r.undoChange().undoChange();
      expect(beforeChanges.view.serverNumber, 1);
      expect(beforeChanges.undoPoint().view.scoreA, 0);
      expect(() => r.point(true).undoChange(), throwsStateError);
    },
  );

  test(
    'one request can contain several players but repeated requests need a rally',
    () {
      final r = lineup().substituteMany(true, [(1, 7), (2, 8)]);
      expect(r.view.a, [7, 8, 3, 4, 5, 6]);
      expect(r.view.substitutionsA, 2);
      expect(() => r.substitute(true, 3, 9), throwsStateError);
      expect(
        () => r.correctNumber(true, 7, 10).substitute(true, 3, 9),
        throwsStateError,
      );
      expect(r.substitute(false, 11, 21).view.substitutionsB, 1);
      expect(
        r
            .point(true)
            .substituteMany(true, [(7, 1), (8, 2)])
            .view
            .substitutionsA,
        4,
      );
      expect(
        () => lineup().substituteMany(true, [(1, 7), (7, 1)]),
        throwsStateError,
      );
      expect(() => lineup().substituteMany(true, []), throwsFormatException);
      expect(r.undoChange().view.substitutionsA, 0);
    },
  );

  test(
    'serialization checks numbers, score order and substitution tampering',
    () {
      final r = lineup().point(false).substitute(false, 12, 21).point(true);
      final decoded = SetRotation.fromJson(r.toJson());
      expect(decoded.toJson(), r.toJson());
      decoded.validateAgainst(1, 1, true, points: [false, true]);
      expect(
        () => decoded.validateAgainst(1, 1, true, points: [true, false]),
        throwsFormatException,
      );
      expect(() => decoded.validateAgainst(2, 1, true), throwsFormatException);
      expect(
        () => SetRotation.fromJson({
          ...r.toJson(),
          'initialA': [1, 1, 3, 4, 5, 6],
        }),
        throwsFormatException,
      );
      expect(
        () => SetRotation.fromJson({
          ...r.toJson(),
          'actions': [
            {
              'type': 'substitution',
              'team': 'A',
              'from': 1,
              'to': 2,
              'a': 0,
              'b': 0,
            },
          ],
        }),
        throwsFormatException,
      );
      expect(
        () => SetRotation.fromJson({
          ...r.toJson(),
          'actions': [
            {
              'type': 'correction',
              'team': 'A',
              'from': 1,
              'to': 7,
              'a': 1,
              'b': 0,
            },
          ],
        }),
        throwsFormatException,
      );
      expect(() => lineup().initialA.add(7), throwsUnsupportedError);
      expect(() => lineup().view.a[0] = 99, throwsUnsupportedError);
    },
  );
}
