class TossDetails {
  final int setNumber;
  final String winner, choice, firstServer;
  final bool teamAStartsLeft;
  const TossDetails({
    required this.setNumber,
    required this.winner,
    required this.choice,
    required this.firstServer,
    required this.teamAStartsLeft,
  });
  Map<String, dynamic> toJson() => {
    'setNumber': setNumber,
    'winner': winner,
    'choice': choice,
    'firstServer': firstServer,
    'teamAStartsLeft': teamAStartsLeft,
  };
  factory TossDetails.fromJson(Map<String, dynamic> json) => TossDetails(
    setNumber: json['setNumber'] as int,
    winner: json['winner'] as String,
    choice: json['choice'] as String,
    firstServer: json['firstServer'] as String,
    teamAStartsLeft: json['teamAStartsLeft'] as bool,
  );
}
