# Addressables Catalog & IL2CPP `link.xml` Reference Summary

- **Addressables Locator:** `AddressablesMainContentCatalog` (`hash=87af2da18d5eb9d032c9fd375bfb1db6`)
- **Total Catalog Entries:** 2182
- **Scenes (13):** `Mother Scene Bandarban MP`, `Mother Scene Coxbazar MP`, `Initial Download Scene`, `Login`, `Menu`, `Mother Scene Barishal MP`, `Mother Scene Jaflong MP`, `Mother Scene Kolkata MP`, `Mother Scene Mohakhali MP`, `Mother Scene MP`, `Mother Scene Rajshahi MP`, `Tutorial`, `Garage`
- **Bus Prefabs (30):** `Apple - ESO1`, `APPLE - MCG7`, `Apple Tigr`, `Apple-AM96`, `Apple-TRX1`, `Apple-Univ`, `Cherry-C410`, `Cherry-SR2`, `Cherry-SR3`, `Irizar`, `Kiwi - 1JOG`, `Kiwi - 1JOV New`, `Kiwi 1J23`, `KIWI 1JLX New`, `Kiwi ABD`, `Kiwi Ai24`, `Kiwi DODE`, `Kiwi PBNA`, `Kiwi-1J04`, `Kiwi-AC19`, `Kiwi-RJ2S`, `Lime Bolt`, `Lime XC1`, `Lime-ATA1`, `Orange-96XG`, `Orange-G9RS`, `Orange-V2XL`, `Otokar`, `RM3`, `Vanilla-BRMT`
- **Scene Bundles (15):** `duplicateassetisolation1_assets_all_073fd434d79cabd475d306f0bb6956c1.bundle`, `b2b_scenes_all_59ecc46a3c8e6ec54cf0b4d2a8efd23c.bundle`, `bandarban_scenes_all_360a04b5fbdb6ad34540cff5f012a709.bundle`, `c6b0647afc4b76cd0b5b83b0dd34f0a1_unitybuiltinshaders_e740a3f40016de7e47ca977e915aa663.bundle`, `d2ch_scenes_all_6cca72d6500fdf6a395214a7c2ee4ba8.bundle`, `d2cox_scenes_all_e9e583d2c192dff6e122f44717819631.bundle`, `d2k_scenes_all_ea1d2958a44b1457edcf85d1104996a4.bundle`, `d2my_scenes_all_3aeda2b1116ab8f6686938b5e5fe0b5f.bundle`, `d2n_scenes_all_7343789142902e05020b9426a5ae9a09.bundle`, `d2r_scenes_all_72fa303fc73ca2dc8c2e7f1817c11873.bundle`, `d2rp_scenes_all_5a373dcaed2a242fdf11f00df5ff90b9.bundle`, `d2s_scenes_all_30aa5d73be70aaeaae03c2121d0e76c2.bundle`, `duplicateassetisolation_assets_all_39e88c222be4993aa716928251f3d7af.bundle`, `k2kol_scenes_all_b10a8b81e2ad187e9d5889c5dd18b64c.bundle`, `motherscenes_scenes_all_f603a23fc945dbbff15a6c25600e2575.bundle`
- **`link.xml` Assemblies:** 27 (key gameplay assembly: `Assembly-CSharp` with 147 classes, `Gley.TrafficSystem` with 13, `Gley.UrbanSystem` with 7)
- **`libil2cpp.so`:** 59,020,280 bytes (ARM64 ELF binary — **omitted** from Git repo; class/method architecture summarized here).

## Unity Mechanism → Godot 4.3 Implementation Map

| Unity Class (`link.xml`) | Godot 4.3 File | Status |
| :--- | :--- | :--- |
| `BusController`, `RCC_CarControllerV3`, `RCC_WheelCollider` | `scripts/bus_controller.gd`, `scripts/systems/vehicle_drive_system.gd` | Wired + Modular Ready |
| `RCC_UISteeringWheelController`, `ButtonPositionController` | `scripts/steering_wheel.gd`, `scripts/systems/steering_input_system.gd` | Wired + Modular Ready |
| `BusStop`, `PassengerHandler`, `HelperIdentity`, `TerminalObject` | `scripts/npc_manager.gd`, `scripts/systems/door_passenger_system.gd` | Wired (Auto Boarding) |
| `RCC_Camera`, `RCC_Mirror`, `RCC_HoodCamera` | `scripts/camera_rig.gd`, `scripts/systems/camera_system.gd` | Wired (Rear/Driver/360) |
| `Gley.TrafficSystem`, `TrafficControlCenter`, `CrossingController` | `scripts/traffic.gd`, `scripts/systems/traffic_signal_system.gd` | Wired (Curve + Signals) |
| `MinimapManager`, `MTAssets.EasyMinimapSystem` | `scripts/minimap.gd`, `scripts/dash_gps.gd` | Wired (Heading-Up GPS) |
| `TollPlazaPole`, `SpeedChecker`, `RepairService`, `CarWashTriggerPayment` | `scripts/systems/route_events_system.gd` | **NEW — Wired into `GameManager`** |
| `LightingManager`, `WeatherController`, `AudioManager` | `scripts/highway_builder.gd`, `scripts/game_manager.gd` | Wired (Auto Day/Night/Rain) |
