import 'set_rotation.dart';

class SetScore {
  final SetRotation? rotation;
  final int setNumber;
  final int teamAScore;
  final int teamBScore;
  final int targetPoints;
  final String firstServer;
  final bool teamAStartsLeft;
  final List<String> teamATimeouts, teamBTimeouts;
  final int? courtSwitchPoint;

  const SetScore({
    required this.setNumber,
    required this.teamAScore,
    required this.teamBScore,
    required this.targetPoints,
    required this.firstServer,
    required this.teamAStartsLeft,
    this.teamATimeouts = const [],
    this.teamBTimeouts = const [],
    this.courtSwitchPoint,
    this.rotation,
  });

  Map<String, Object?> toJson() {
    return {
      'setNumber': setNumber,
      'teamAScore': teamAScore,
      'teamBScore': teamBScore,
      'targetPoints': targetPoints,
      'firstServer': firstServer,
      'teamAStartsLeft': teamAStartsLeft,
      'teamATimeouts': teamATimeouts,
      'teamBTimeouts': teamBTimeouts,
      'courtSwitchPoint': courtSwitchPoint,
      'rotation': rotation?.toJson(),
    };
  }

  factory SetScore.fromJson(Map<String, dynamic> json) {
    return SetScore(
      setNumber: json['setNumber'] as int,
      teamAScore: json['teamAScore'] as int,
      teamBScore: json['teamBScore'] as int,
      targetPoints: json['targetPoints'] as int,
      firstServer: json['firstServer'] as String,
      teamAStartsLeft: json['teamAStartsLeft'] as bool,
      teamATimeouts: List<String>.from(json['teamATimeouts'] as List? ?? []),
      teamBTimeouts: List<String>.from(json['teamBTimeouts'] as List? ?? []),
      courtSwitchPoint: json['courtSwitchPoint'] as int?,
      rotation: json['rotation'] == null
          ? null
          : SetRotation.fromJson(
              Map<String, dynamic>.from(json['rotation'] as Map),
            ),
    );
  }
}
