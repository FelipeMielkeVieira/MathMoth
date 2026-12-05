# Statistics save

Statistics are stored separately from settings and level progress in
`user://statistics.tres`. Existing players start with empty statistics; past
events cannot be reconstructed. The save is local to the game installation's
user-data directory and is not sent anywhere.

- `playtimeSeconds`: approximate unpaused game runtime, including menus and the
  tutorial. It excludes time while the game tree is paused. Use
  `getPlaytimeHours()` to convert it to hours.
- `enemiesDefeated`: defeats by enemy type. `Gecko` and `MinorGecko` are
  separate; a Beetle counts only after its second hit. An enemy that attacks
  and leaves is not a defeat.
- `levelsStarted`, `levelsCompleted`, and `levelsLost`: attempts that reached
  gameplay, completions, and defeats. Opening options and returning does not
  start another attempt. Abandoning a level is not a defeat.
- `completionsByLevel` and `lossesByLevel`: counts keyed by level number.
- `livesLostByEnemy` and `livesLostByContent`: actual lives removed, attributed
  to the attacking enemy and its equation content. Content keys 1–5 represent
  Roman numerals, multiplication/division, percentages, powers/roots, and
  first-degree equations. `Unknown` or content `0` indicates missing attribution.

The three `get...Most...()`/`getHardestContents()` methods return all tied keys,
or an empty array if there are no events. Raw loss counts do not account for
how often a content or enemy appeared and do not by themselves measure a
student's mathematical ability.

Changes are saved at level transitions, after a completion or defeat, every
30 seconds of unpaused runtime, and during normal shutdown. A crash can lose
events since the last save. Save errors are logged; an invalid or unsupported
statistics file is not overwritten, and statistics recording is disabled until
the file is repaired or moved. Existing settings and progress saves are not
modified by statistics.
