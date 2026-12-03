import 'set_score.dart';
import 'toss_details.dart';

class VolleyballMatch {
  final String id;
  final String teamA;
  final String teamB;
  final int bestOf;
  final int pointsPerSet;
  final DateTime completedAt;
  final List<SetScore> sets;
  final String winner;
  final List<TossDetails> tosses;
  final bool? decidingTossSkipped;
  final String status;
  final String? stopReason;
  final SetScore? unfinishedSet;
  bool get isStopped => status == 'stopped';

  const VolleyballMatch({
    required this.id,
    required this.teamA,
    required this.teamB,
    required this.bestOf,
    required this.pointsPerSet,
    required this.completedAt,
    required this.sets,
    required this.winner,
    this.tosses = const [],
    this.decidingTossSkipped,
    this.status = 'completed',
    this.stopReason,
    this.unfinishedSet,
  });

  int get teamASetsWon =>
      sets.where((set) => set.teamAScore > set.teamBScore).length;
  int get teamBSetsWon =>
      sets.where((set) => set.teamBScore > set.teamAScore).length;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'teamA': teamA,
      'teamB': teamB,
      'bestOf': bestOf,
      'pointsPerSet': pointsPerSet,
      'completedAt': completedAt.toIso8601String(),
      'sets': sets.map((set) => set.toJson()).toList(),
      'winner': winner,
      'tosses': tosses.map((toss) => toss.toJson()).toList(),
      'decidingTossSkipped': decidingTossSkipped,
      'status': status,
      'stopReason': stopReason,
      'unfinishedSet': unfinishedSet?.toJson(),
    };
  }

  factory VolleyballMatch.fromJson(Map<String, dynamic> json) {
    return VolleyballMatch(
      id: json['id'] as String,
      teamA: json['teamA'] as String,
      teamB: json['teamB'] as String,
      bestOf: json['bestOf'] as int,
      pointsPerSet: json['pointsPerSet'] as int,
      completedAt: DateTime.parse(json['completedAt'] as String),
      sets: (json['sets'] as List<dynamic>)
          .map((set) => SetScore.fromJson(set as Map<String, dynamic>))
          .toList(),
      winner: json['winner'] as String,
      tosses: (json['tosses'] as List? ?? [])
          .map((toss) => TossDetails.fromJson(toss as Map<String, dynamic>))
          .toList(),
      decidingTossSkipped: json['decidingTossSkipped'] as bool?,
      status: json['status'] as String? ?? 'completed',
      stopReason: json['stopReason'] as String?,
      unfinishedSet: json['unfinishedSet'] == null
          ? null
          : SetScore.fromJson(json['unfinishedSet'] as Map<String, dynamic>),
    );
  }
}
