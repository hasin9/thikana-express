# Thikana Express Bus GLB Optimization Report

Original model was exported as unindexed triangle soup with 4K PNG textures (`220 MB` disk / `370.4 MB` VRAM).
Using custom position+UV welding + `meshoptimizer` simplification + `sharp` texture compression:

| Metric | Original | Optimized (`assets/models/Thikana_Express_bus.glb`) | Reduction |
|---|---:|---:|---:|
| File size (disk) | `220 MB` (`230,083,288 B`) | **`4.43 MB`** | **~98.0%** |
| Total GPU VRAM | `370.4 MB` | **`12.50 MB`** | **~96.6%** |
| Triangles | `1,994,218` | **`39,990`** | **~50× fewer** |
| Vertices | `5,982,654` | **`33,632` (`u16` indices)** | **~178× fewer** |
| Base color texture | `4096×4096` PNG (`21.75 MB`) | `1024×1024` JPEG (`0.21 MB`) | **~99.0%** |
| Normal texture | `4096×4096` PNG (`14.84 MB`) | `1024×1024` PNG (`1.07 MB`) | **~92.8%** |
| Simplification error | — | `0.00101` | Negligible visual loss |
| Compression extensions | None | **None (100% native Godot 4)** | Plug & play |

## Notes for Future Upgrades
- The source GLB contains **1 merged mesh** (`draws: 1`), so all 4 wheels are fused with the body.
- Godot physics uses 4 separate `VehicleWheel3D` nodes for smooth driving, suspension, and steering.
- To make the visible wheels spin and turn later, separate the 4 wheels in Blender (`Wheel_FL`, `Wheel_FR`, `Wheel_RL`, `Wheel_RR`) and attach them as children of the `VehicleWheel3D` nodes in `scenes/bus.tscn`.
