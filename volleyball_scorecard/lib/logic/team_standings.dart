import '../data/team_repository.dart';
import '../models/team.dart';
import '../models/volleyball_match.dart';

class TeamStanding {
  final String name;
  int played = 0,
      wins = 0,
      setsFor = 0,
      setsAgainst = 0,
      pointsFor = 0,
      pointsAgainst = 0;
  int rank = 0;
  TeamStanding(this.name);
  int get losses => played - wins;
  int get setDifference => setsFor - setsAgainst;
  int get pointDifference => pointsFor - pointsAgainst;
}

List<TeamStanding> calculateStandings(
  List<Team> teams,
  List<VolleyballMatch> matches,
) {
  final rows = <String, TeamStanding>{};
  TeamStanding row(String name) => rows.putIfAbsent(
    TeamRepository.normalize(name),
    () => TeamStanding(name),
  );
  for (final team in teams) {
    row(team.name);
  }
  for (final match in matches) {
    if (match.isStopped) continue;
    final a = row(match.teamA), b = row(match.teamB);
    a.played++;
    b.played++;
    row(match.winner).wins++;
    for (final set in match.sets) {
      a.pointsFor += set.teamAScore;
      a.pointsAgainst += set.teamBScore;
      b.pointsFor += set.teamBScore;
      b.pointsAgainst += set.teamAScore;
      if (set.teamAScore > set.teamBScore) {
        a.setsFor++;
        b.setsAgainst++;
      } else {
        b.setsFor++;
        a.setsAgainst++;
      }
    }
  }
  final result = rows.values.toList();
  result.sort((a, b) {
    var comparison = b.wins.compareTo(a.wins);
    if (comparison == 0) {
      comparison = b.setDifference.compareTo(a.setDifference);
    }
    if (comparison == 0) {
      comparison = b.pointDifference.compareTo(a.pointDifference);
    }
    return comparison == 0
        ? a.name.toLowerCase().compareTo(b.name.toLowerCase())
        : comparison;
  });
  for (var i = 0; i < result.length; i++) {
    final tied =
        i > 0 &&
        result[i].wins == result[i - 1].wins &&
        result[i].setDifference == result[i - 1].setDifference &&
        result[i].pointDifference == result[i - 1].pointDifference;
    result[i].rank = tied ? result[i - 1].rank : i + 1;
  }
  return result;
}
