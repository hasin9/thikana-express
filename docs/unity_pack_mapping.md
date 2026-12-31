# Unity Modular Pack → Godot 4.3 Mapping & Folder Tree

## Proposed Clean Modular Folder Tree
```text
thikana-express/
├── .gitignore
├── missing_links.md
├── material_map.json              # 814 material → texture slot mappings
├── ai_pack/                       # Extracted indexes (mesh/texture/summary)
│   ├── ai_summary.json
│   ├── mesh_index.json            # 1,396 modular OBJs
│   └── texture_index.json         # 1,200 texture entries
├── Others but important/          # Reference only (NO raw binaries pushed)
│   ├── README.md
│   ├── RuntimeInitializeOnLoads.json
│   ├── ScriptingAssemblies.json
│   ├── metadata_summary.json
│   └── metadata_summary.md
├── docs/
│   └── unity_pack_mapping.md
├── assets/models/unity_pack/      # Strict modular separation (NEVER merged!)
│   ├── vehicles/{body_and_exterior,wheels,doors,dashboard,interior}/
│   ├── world/{roads,buildings,vegetation,props}/
│   └── characters/
├── assets/textures/unity_pack/
├── scenes/
│   ├── vehicles/modular_bus_rig.tscn
│   └── world/world_alignment_root.tscn
└── scripts/systems/
    ├── vehicle_drive_system.gd
    ├── steering_input_system.gd
    ├── door_passenger_system.gd
    ├── camera_system.gd
    ├── traffic_signal_system.gd
    └── ui_hud_system.gd
```

## Modular Mesh Classification (1,396 OBJs, 292.97 MB)

| Category | Files | Size (MB) | Sample OBJs |
| :--- | ---: | ---: | :--- |
| `characters` | 4 | 2.15 | `female_driver_197427.obj`, `LowPoly_Chari_196907.obj`, `Blake_53951.obj` |
| `vehicles/body_and_exterior` | 332 | 111.15 | `Truck(Clone)_197059.obj`, `bus_body_197470.obj`, `Chassis_197335.obj` |
| `vehicles/dashboard` | 45 | 24.38 | `Highpoly_Dashboard.002_197343.obj`, `Highpoly_Dashboard_196975.obj`, `Lowpoly_Dashboard_196850.obj` |
| `vehicles/doors` | 24 | 4.45 | `Left_Door(Clone)_197041.obj`, `Right_Door(Clone)_197042.obj`, `Left_Door_197037.obj` |
| `vehicles/interior` | 35 | 18.03 | `Interior_197009.obj`, `Interior_197008.obj`, `Interior_197007.obj` |
| `vehicles/wheels` | 220 | 37.49 | `Wheel_FR_196694.obj`, `Wheel_RR_196935.obj`, `Wheel_RL_196724.obj` |
| `world/buildings` | 10 | 4.80 | `Station_117126.obj`, `ChotpotiShop.001_116836.obj`, `Mosque_81799.obj` |
| `world/props` | 649 | 66.34 | `Plane.026hh_197274.obj`, `Plane.026_196789.obj`, `model_196791.obj` |
| `world/roads` | 53 | 22.26 | `P1_Cox_FootPath_81825.obj`, `1V1L_RoadSet_72654.obj`, `P1_Cox__Road_81806.obj` |
| `world/vegetation` | 24 | 1.92 | `M_P2_Tree_14_LOD0_116817.obj`, `M_P2_Tree_15_LOD0_81784.obj`, `Coconut_Palm_LOD0_1067.obj` |
