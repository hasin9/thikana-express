# Unity IL2CPP Metadata & Mechanism Summary

- **Format:** Unity IL2CPP (`magic=0xfab11baf`, `version=31`)
- **Raw metadata size:** 9,998,544 bytes (omitted from repo)
- **data.unity3d size:** 2,993,745 bytes (omitted from repo)
- **Managed/ folder:** Not present (IL2CPP build)
- **Assemblies:** 159 total (126 Unity, 33 custom/3rd-party)
- **RuntimeInitializeOnLoad hooks:** 33

## Key Custom & Third-Party Assemblies
- `Assembly-CSharp-firstpass.dll`
- `Assembly-CSharp.dll`
- `PerfectCullingRuntime.dll`
- `AppleAuth.dll`
- `Gley.TrafficSystem.dll`
- `MeshBakerCore.dll`
- `PhotonUnityNetworking.dll`
- `MeshBakerExamples.dll`
- `PhotonRealtime.dll`
- `IngameDebugConsole.Runtime.dll`
- `NativeGallery.Runtime.dll`
- `Gley.TrafficSystem.User.dll`
- `PhotonChat.dll`
- `PhotonUnityNetworking.Demos.dll`
- `PhotonUnityNetworking.Utilities.dll`
- `FbxBuildTestAssets.dll`
- `Campfire.dll`
- `Gley.UrbanSystem.dll`
- `com.srejonkhan.firebase-rest-client.dll`
- `Cinemachine.dll`
- `GoogleMobileAds.Common.dll`
- `GoogleMobileAds.dll`
- `websocket-sharp.dll`
- `Facebook.Unity.Settings.dll`
- `GoogleMobileAds.Core.dll`
- `Facebook.Unity.dll`
- `DOTween.dll`
- `GoogleMobileAds.Ump.dll`
- `Photon3Unity3D.dll`
- `Facebook.Unity.Android.dll`
- `Newtonsoft.Json.dll`
- `GoogleMobileAds.Android.dll`
- `GoogleMobileAds.Ump.Android.dll`

## Extracted System Symbols → Godot 4.3 Equivalents

### `vehicle_drive` → `scripts/systems/vehicle_drive_system.gd`
`BrakeLight`, `BusController`, `CoinFuelPay`, `CommonTaskForEmergencyFuelService`, `ControllerGarageFuel`, `ControllerGarageHorn`, `EmergencyFuelPayAds`, `EmergencyFuelPayCoin`, `EmergencyFuelService`, `Fuel`, `FuelDial`, `FuelInPercentage`, `FuelPump`, `FuelReward`, `GarageItemFuel`, `GarageItemHorn`, `GarageSOFuel`, `GarageSOHorn`, `GearShiftDown`, `GearShiftDown_performed`, `GearShiftTo`, `GearShiftUp`, `GearShiftUp_performed`, `GetFuels`, `GetHeadLights`, `GetHorns`, `HasDataHorn`, `HeadLight`, `HeadLightProjector`, `HighBeamHeadLight`, `Horn`, `HornLocal`, `HornRPC`, `LoadDataHorn`, `OnFuelRefuelingComplete`, `OnGearShiftDown`, `OnGearShiftUp`, `RCC_AICarController`, `RCC_AICarController_OnRCCAIDestroyed`, `RCC_AICarController_OnRCCAISpawned`, `RCC_Camera`, `RCC_CameraCarSelection`, `RCC_Camera_OnBCGCameraSpawned`, `RCC_CarControllerV3`, `RCC_CarControllerV3_OnRCCPlayerCollision`

### `steering_input` → `scripts/systems/steering_input_system.gd`
`ComputeSteerAngle`, `GetSteeringWheelInput`, `MobileController`, `MobileControllers`, `NOSButtonSteeringWheel`, `OculusTouchController`, `OpenVROculusTouchController`, `RCC_UISteeringWheelController`, `SetCounterSteering`, `SetCounterSteeringByToggle`, `SetMobileController`, `SetSteering`, `SetSteeringLimit`, `SetSteeringLimitByToggle`, `SetSteeringWheelSensitivity`, `SteerAngle`, `SteeringWheel`, `SteeringWheelControlling`, `SteeringWheelEventsInit`, `SteeringWheelInit`, `SteeringWheelRotateAround`, `counterSteering`, `counterSteeringFactor`, `counterSteeringMaximum`, `counterSteeringMinimum`, `get_SteerAngle`, `highSpeedSteerAngleAtspeedMaximum`, `highSpeedSteerAngleAtspeedMinimum`, `highSpeedSteerAngleMaximum`, `highSpeedSteerAngleMinimum`, `mobileController`, `mobileControllerEnabled`, `mobileControllers`, `orgSteerAngle`, `orgSteeringWheelRot`, `steeringWheelController`, `useCounterSteering`, `AzimuthAndAlitutudeToTilt`, `SetTilt`, `SetTiltSensitivity`, `TPSTiltAngle`, `TPSTiltMaximum`, `TPSTiltMultiplier`, `Tilt`, `TiltMode`

### `doors_passengers_terminal` → `scripts/systems/door_passenger_system.gd`
`BusDoorBtn`, `BusStop`, `BusStopType`, `DoorStatus`, `MainDoor`, `PassengerHandler`, `SDoorStatus`, `SideDoor`, `TerminalController`, `TutorialPassengerHandler`, `_busStops`, `busDoorPos`, `busDoorToggle`, `busStop`, `busStopType`, `currentBusStop`, `onlySideDoorSiennaSign`, `passengerHandler`, `terminalController`, `AuthenticationTicketExpired`, `GetMultiplayerTicket`, `HasDataTicket`, `SaveMultiplayerTicket`, `ShowTicketCount`, `StoreMultiplayerTicket`, `Ticket`, `TicketDataCache`, `UseOneTicket`, `isTicket`, `m_CurrentTicket`, `m_FirstUsedTicket`, `m_Tickets`, `multiplayerTicket`, `multiplayerTicketFetched`, `multiplayerTicketName`, `runnedmultiplayerTicketmusicmusicVolumemust`, `ticket`, `ticketCountText`

### `camera_mirrors` → `scripts/systems/camera_system.gd`
`BCGCamera`, `CameraFollow`, `CameraMode`, `CameraPositions`, `ChangeCamera`, `ChangeCameraXOffset`, `ChangeCameraYOffset`, `ChangeCamera_performed`, `IsMirrored`, `Mirror`, `MirrorOnce`, `Mirrored`, `OnBCGCameraSpawned`, `OnChangeCamera`, `RCC_Camera_OnBCGCameraSpawned`, `RCC_InputManager_OnChangeCamera`, `RCC_Mirror`, `UpdateCameraPositions`, `XRMirrorViewBlitDesc`, `_activeCameraPositions`, `activeCameraPositions`, `add_OnBCGCameraSpawned`, `add_OnChangeCamera`, `autoChangeCameraTimer`, `currentCameraMode`, `ger_OnChangeCameraRCC_WheelColliderRCS`, `get_ChangeCamera`, `lastCameraMode`, `m_Camera_ChangeCamera`, `onBCGCameraSpawned`, `onChangeCamera`, `remove_OnBCGCameraSpawned`, `remove_OnChangeCamera`, `useAutoChangeCamera`, `useCinematicCameraMode`, `useFixedCameraMode`, `useHoodCameraMode`, `useOrbitInHoodCameraMode`, `useOrbitInTPSCameraMode`, `useTopCameraMode`, `useWheelCameraMode`, `cameraMode`, `mirrors`

### `traffic_navigation` → `scripts/systems/traffic_signal_system.gd`
`ActiveIntersectionChangedHandler`, `AddMinimapItemToBeHighlighted`, `AddTrafficWaypoint`, `AllLightsIntersections`, `AllTrafficWaypoints`, `ConstructAllMinimapComponents`, `CountQuantityOfMinimapItemsInHighlight`, `CreateMinimapData`, `CreateNewMinimapScannerBeside`, `DisabledWaypointsManager`, `DoScanInThisAreaOfComponentAndShowOnMinimap`, `DummyPedestrianWaypointsDataHandler`, `EasyMinimapSystem`, `ForceMinimapRoutesToCalculateOrUpdateAllCac`, `GetAllTrafficWaypointsInCell`, `GetListOfAllMinimapCamerasInThisScene`, `GetListOfAllMinimapCompassInThisScene`, `GetListOfAllMinimapItemsInThisScene`, `GetListOfAllMinimapLinesInThisScene`, `GetListOfAllMinimapRenderersInThisScene`, `GetListOfAllMinimapRoutesInThisScene`, `GetListOfAllMinimapScannersInThisScene`, `GetListOfAllMinimapTextsInThisScene`, `GetMinimapItemsSizeGlobalMultiplier`, `GetTrafficWaypointsAroundPosition`, `HolderMinimap`, `IPedestrianWaypointsDataHandler`, `IntersectionManager`, `Minimap`, `MinimapCamera`, `MinimapCompass`, `MinimapDataGlobal`, `MinimapDataHolder`, `MinimapFog`, `MinimapItem`, `MinimapItemOfPool`, `MinimapLine`, `MinimapManager`, `MinimapRenderer`, `MinimapRendererEvents`, `MinimapRoutes`, `MinimapScanner`, `MinimapText`, `OnClickInMinimapRendererArea`, `OnClickInMinimapRendererArea_DoubleClickRou`

### `ui_garage_economy` → `scripts/systems/ui_hud_system.gd`
`CoinFuelPay`, `CommonTaskForEmergencyFuelService`, `ControllerGarage`, `ControllerGarageBumper`, `ControllerGarageBus`, `ControllerGarageCharm`, `ControllerGarageFuel`, `ControllerGarageHorn`, `ControllerGarageLight`, `ControllerGarageOtherItem`, `ControllerGaragePaint`, `ControllerGarageSteering`, `ControllerGarageWheel`, `DashboardUI`, `EmergencyFuelPayAds`, `EmergencyFuelPayCoin`, `EmergencyFuelService`, `GarageSOFuel`, `GarageSOHorn`, `GarageSOLight`, `GarageSOSteering`, `emergencyFuelAmountToGive`, `emergencyFuelCost`, `emergencyFuelCostText`, `emergencyFuelCurrentCoinText`, `emergencyFuelPayAdsBtn`, `emergencyFuelPayCoinBtn`, `emergencyFuelPopup`, `emergencyFuelServiceBtn`, `GarageSOBumper`, `GarageSOCharm`, `GarageSOWheel`, `SpeedoMeterDial`, `controllerGarageBus`

