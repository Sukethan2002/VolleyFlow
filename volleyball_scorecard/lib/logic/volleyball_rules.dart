class VolleyballRules {
  static int finalSetTarget(
    int bestOf,
    int normalTarget, {
    int? selectedTarget,
  }) => bestOf == 5
      ? (normalTarget >= 20 ? 15 : normalTarget)
      : (selectedTarget ?? normalTarget);

  static int finalCourtSwitchPoint(int target) => (target + 1) ~/ 2;
}
