// An entrant references a stable team slot, or the winner of an earlier match.
class DrawEntrant {
  final String? slotId;
  final int? winnerOf;
  const DrawEntrant.slot(this.slotId) : winnerOf = null;
  const DrawEntrant.winner(this.winnerOf) : slotId = null;
}

class Fixture {
  final String id;
  final int round, number;
  final DrawEntrant first;
  final DrawEntrant? second;
  bool get isBye => second == null;
  const Fixture({
    required this.id,
    required this.round,
    required this.number,
    required this.first,
    required this.second,
  });
}
