# Knockout tournaments

Tournaments → Create tournament → enter a name, venue and 2–64 teams.
The venue is saved with the tournament and can be edited later without changing
the draw or fixture dates. Older tournaments can add a venue from their header.

- **Random draw:** search existing teams or enter new names for every team. Names
  must be unique. The draw is shuffled once and its order is stored on the device.
  Teams selected in one field disappear from the other fields' suggestions.
  Changing that selection makes the previous team available again. The same
  filtering applies when assigning slots or adding teams; typed duplicates are
  still rejected.
- **A, B, C slots:** generate a draw first, then tap a slot to assign a team.
  Labels continue as AA, AB, etc. after Z. Assignments update every round that
  references the slot, including teams advancing by a bye.

The generator creates a power-of-two bracket. It assigns the required byes in
the first round, with no empty-versus-empty fixtures. Played matches are numbered
consecutively; later rounds reference winners of earlier matches. No result is
assumed for a contested match.

Each playable fixture has an optional editable date. Removing a date and deleting
a tournament require confirmation. The shared header, footer, gradient and glass
surfaces remain available throughout setup.

Switch between **Matches** and **Bracket tree**. The tree connects opening-round
matches on the left through successive rounds to the final on the right. Drag
in either direction to explore a large draw, pinch to zoom, and use Reset bracket
view to return to its starting position. Dates can be edited from tree cards as
well as the match list. Long team names show their full value in a tooltip.

**Add team** appends one slot, preserves the order and assignments of existing
slots, recalculates the bracket and byes, and clears all fixture dates. The popup
explains this before saving. Manual draws may add an unnamed slot; random draws
require the new team's name. Existing teams are not shuffled again.

New named teams are also saved to Teams. Deleting a team unassigns its tournament
slots while preserving the draw and dates. This first stage supports draw setup
and scheduling; live tournament scoring, advancement by scored results, league
tables and groups are separate future work.

Backups include tournaments, assignments, draw order and dates. Replace restores
the backup's tournaments; older backups without tournaments restore none. Merge
adds tournaments with new IDs and keeps the current version when an ID already
exists, preserving the existing draw and dates. The merge preview states this.
