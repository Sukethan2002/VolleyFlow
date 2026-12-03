import 'package:flutter/material.dart';

class LiveScore {
  final String teamA, teamB;
  final int a, b, aSets, bSets, set;
  const LiveScore(
    this.teamA,
    this.teamB,
    this.a,
    this.b,
    this.aSets,
    this.bSets,
    this.set,
  );
}

/// Retains navigation to the mounted scoring route while browsing other tabs.
class LiveMatchSession {
  static final tossOpen = ValueNotifier<bool>(false);
  static VoidCallback? resumeToss;
  static final score = ValueNotifier<LiveScore?>(null);
  static Route<dynamic>? liveRoute;
  static Route<dynamic>? browserRoute;
  static VoidCallback? resume;
  static Future<void> Function()? discardAndStartNew;
}
