# Asset mapping audit

Generated against the supplied Unity extraction. Modular OBJ files remain separate under `assets/models/modular/`; PNGs remain under `assets/textures/source/`. Original mapping JSON is preserved under `assets/metadata/`.

## Automated findings
- Exact OBJ filename references in `scene_links.json`: checked against extracted OBJ inventory.
- Texture path IDs in `material_map.json` and `scene_links.json`: checked against `texture_index.json` and extracted PNG inventory.
- Unity mesh path IDs: checked against `mesh_index.json`.
- Texture filename aliases/case variants and material names without texture assignments are listed when they cannot be resolved exactly.
- Unity transforms are not applied to scene placement because export metadata does not provide a verified Godot coordinate conversion; unmatched placements remain manual alignment work.

See `assets/metadata/link_audit.json` for counts and unresolved items. No missing link was guessed or auto-repaired.
