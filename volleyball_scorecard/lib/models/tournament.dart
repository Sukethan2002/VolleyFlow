class TournamentSlot {
  final String id;
  final String? name;
  const TournamentSlot(this.id, [this.name]);
  Map<String, dynamic> toJson() => {'id': id, 'name': name};
  factory TournamentSlot.fromJson(Map<String, dynamic> json) =>
      TournamentSlot(json['id'] as String, json['name'] as String?);
}

String slotLabel(int index) {
  var value = index + 1;
  var label = '';
  while (value > 0) {
    value--;
    label = String.fromCharCode(65 + value % 26) + label;
    value ~/= 26;
  }
  return label;
}

class Tournament {
  final String id, name, venue;
  final DateTime createdAt;
  final bool randomDraw;
  final List<TournamentSlot> slots;
  final Map<String, DateTime> dates;
  const Tournament({
    required this.id,
    required this.name,
    this.venue = '',
    required this.createdAt,
    required this.randomDraw,
    required this.slots,
    this.dates = const {},
  });

  Tournament copyWith({
    List<TournamentSlot>? slots,
    Map<String, DateTime>? dates,
    String? venue,
  }) => Tournament(
    id: id,
    name: name,
    venue: venue ?? this.venue,
    createdAt: createdAt,
    randomDraw: randomDraw,
    slots: slots ?? this.slots,
    dates: dates ?? this.dates,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'venue': venue,
    'createdAt': createdAt.toIso8601String(),
    'randomDraw': randomDraw,
    'slots': slots.map((s) => s.toJson()).toList(),
    'dates': dates.map((k, v) => MapEntry(k, v.toIso8601String())),
  };

  factory Tournament.fromJson(Map<String, dynamic> json) {
    final result = Tournament(
      id: json['id'] as String,
      name: json['name'] as String,
      venue: json['venue'] as String? ?? '',
      createdAt: DateTime.parse(json['createdAt'] as String),
      randomDraw: json['randomDraw'] as bool,
      slots: (json['slots'] as List)
          .map(
            (s) => TournamentSlot.fromJson(Map<String, dynamic>.from(s as Map)),
          )
          .toList(),
      dates: (json['dates'] as Map).map(
        (k, v) => MapEntry(k as String, DateTime.parse(v as String)),
      ),
    );
    result.validate();
    return result;
  }

  void validate() {
    if (dates.values.any((d) => d.year < 2000 || d.year > 2100)) {
      throw const FormatException(
        'Tournament match dates must be between 2000 and 2100.',
      );
    }
    if (id.trim().isEmpty ||
        id.length > 200 ||
        name.trim().isEmpty ||
        name.length > 100 ||
        venue.length > 150 ||
        slots.length < 2 ||
        slots.length > 64 ||
        slots.map((s) => s.id).toSet().length != slots.length ||
        slots.any((s) => s.id.trim().isEmpty || s.id.length > 200)) {
      throw const FormatException('Invalid tournament. Use 2–64 teams.');
    }
    var bracketSize = 2;
    while (bracketSize < slots.length) {
      bracketSize *= 2;
    }
    final fixtureIds = <String>{};
    for (
      var round = 1, count = bracketSize ~/ 2;
      count >= 1;
      round++, count ~/= 2
    ) {
      for (var match = 1; match <= count; match++) {
        fixtureIds.add('r${round}m$match');
      }
    }
    if (dates.keys.any((id) => !fixtureIds.contains(id))) {
      throw const FormatException(
        'Tournament contains dates for unknown matches.',
      );
    }
    final names = <String>{};
    for (final s in slots) {
      if (s.name == null) continue;
      final key = s.name!.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
      if (key.isEmpty || s.name!.length > 200 || !names.add(key)) {
        throw const FormatException(
          'Each team can appear only once in a tournament.',
        );
      }
    }
  }
}
