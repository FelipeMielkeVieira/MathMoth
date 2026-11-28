# MathMoth

## Display

The game uses a 640×360 logical canvas. It scales proportionally to the window
or screen; other aspect ratios have black bars rather than stretching the game.
Fullscreen uses the current monitor's resolution. In windowed mode, the
resolution options include 640×360 and sizes that fit the current monitor's
usable area. A previously saved window size that is too large is reduced to
fit, and the window is centered within that area when the platform supports
window positioning.

Very small displays may make text difficult to read. OS display scaling,
multiple monitors, drivers, and graphics hardware can differ, so test the
exported game on the actual classroom computers before use.

## Level questions

Waves are configured in `math-moth/Scripts/Services/LevelService.gd`; math
limits and allowed percentages are in `math-moth/Data/Levels/`. A wave can
require division with `"operator": "/"`. Percentage values are independent
of the base-number range: the generator chooses among configured percentages
that have at least one valid integer-answer question within the level limits.

## Debugging in Godot

Run the project with the Godot editor and press **F1** to open the debug panel.
It can unlock all available packages and levels for the current session, cycle
game speed between 1x, 2x and 4x, skip the current wave, or complete the
current level. Skipping and completing require an unpaused, started level.
Skipping the last wave or completing a level runs the normal ending and saves
completion progress. This also marks all earlier levels as completed. Session
unlocking does not mark levels as completed and does not modify the save; it
also bypasses the opening story and tutorial.

The panel is loaded only by an editor build and its script is excluded by the
export presets, including debug exports. Keep that exclusion in any new preset.
This is not protection against someone modifying the game or its save files.