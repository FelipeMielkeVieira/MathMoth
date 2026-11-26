# MathMoth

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