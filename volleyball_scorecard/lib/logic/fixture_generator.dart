import '../models/fixture.dart';
import '../models/tournament.dart';

List<List<Fixture>> knockoutDraw(Tournament tournament) {
  tournament.validate();
  var size = 2;
  while (size < tournament.slots.length) {
    size *= 2;
  }
  final opening = <Fixture>[];
  final contested = tournament.slots.length - size ~/ 2;
  var slot = 0, number = 1;
  for (var i = 0; i < size ~/ 2; i++) {
    opening.add(
      Fixture(
        id: 'r1m${i + 1}',
        round: 1,
        number: i < contested ? number++ : 0,
        first: DrawEntrant.slot(tournament.slots[slot++].id),
        second: i < contested
            ? DrawEntrant.slot(tournament.slots[slot++].id)
            : null,
      ),
    );
  }
  final rounds = [opening];
  while (rounds.last.length > 1) {
    final previous = rounds.last;
    DrawEntrant advance(Fixture match) =>
        match.isBye ? match.first : DrawEntrant.winner(match.number);
    final round = rounds.length + 1;
    rounds.add([
      for (var i = 0; i < previous.length; i += 2)
        Fixture(
          id: 'r${round}m${i ~/ 2 + 1}',
          round: round,
          number: number++,
          first: advance(previous[i]),
          second: advance(previous[i + 1]),
        ),
    ]);
  }
  return rounds;
}

String entrantName(Tournament tournament, DrawEntrant entrant) {
  if (entrant.winnerOf != null) return 'Winner of match ${entrant.winnerOf}';
  final index = tournament.slots.indexWhere((s) => s.id == entrant.slotId);
  return tournament.slots[index].name ?? 'Slot ${slotLabel(index)}';
}
