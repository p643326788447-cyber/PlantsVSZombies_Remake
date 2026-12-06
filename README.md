# Garden Guardians — Godot 4 remake

This branch introduces a new Godot 4.7-compatible entry point while retaining the imported Godot 3 source, assets, and GPL-3.0 license in the repository.

## Current remake prototype
- Offline 2D lane-defense gameplay with five lanes.
- Animated opening screen with a progress bar.
- Original, procedurally drawn cartoon plants and zombies (no copied PvZ artwork).
- Plant selection, sun economy, projectiles, incoming waves, and win/lose states.
- Persian/English menu labels.
- Simple in-game garden tile editor with local save to `user://custom_garden_map.json`.

## Open in Godot
Open this repository folder as a project in Godot 4.7 or later. The entry scene is `res://modern/Main.tscn`.

## Important status
This is a new Godot 4 prototype, not a complete automated conversion of every legacy Godot 3 scene/script. The original source is preserved for staged migration. The project has not yet been run in the Godot editor or tested on Android; visual and runtime verification is still required.

## License and attribution
The imported upstream project is by its original contributors and is licensed under GPL-3.0. See the retained `LICENSE` file and upstream repository: https://github.com/wolda-wolda/PlantsVS.Zombie. Original upstream assets remain subject to their own notices/terms. New prototype code in this branch is provided under GPL-3.0 as part of this derivative repository.
