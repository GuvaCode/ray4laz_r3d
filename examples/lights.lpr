program lightsP;

{$mode objfpc}{$H+}

uses
  SysUtils, Math, raylib, raymath, r3d, common;

const
  MAX_LIGHTS = 1024;
  GRID       = 10;

var
  // Environment & Scene
  env: PR3D_Environment;
  ground, pillar, bulb: TR3D_Mesh;
  groundMat, pillarMat, bulbMat: TR3D_Material;

  // Instanced geometry
  pillars, bulbs: TR3D_InstanceBuffer;
  pillarPositions: PVector3;
  bulbPositions: PVector3;
  bulbColors: PColor;

  // Lights
  lights: array[0..MAX_LIGHTS - 1] of TR3D_Light;
  lightSeeds: array[0..MAX_LIGHTS - 1] of TVector3;
  moon, spot: TR3D_Light;
  moonShadow, spotShadow: TR3D_ShadowMap;

  // Settings
  lightCount: Integer = 128;
  lightRange: Single = 5.0;
  lightEnergy: Single = 2.0;
  animate: Boolean = True;
  moonOn: Boolean = True;
  spotOn: Boolean = True;
  softness: Single = 2.0;
  fog: Boolean = True;
  fogDensity: Single = 0.02;
  time_val: Single = 0.0;

  // Camera & Loop vars
  orbit: TOrbitCamera;
  camera: TCamera3D;
  i: Integer;
  color: TColor;
  s: TVector3;

begin
  InitWindow(1280, 720, '[r3d] - Lights');
  SetTargetFPS(60);

  R3D_Init();
  env := R3D_GetEnvironment(nil);
  R3D_SetAntiAliasingMode(nil, R3D_ANTI_ALIASING_MODE_FXAA);

  // ========================================
  // NIGHT ENVIRONMENT
  // ========================================
  env^.background.color := ColorCreate(6, 8, 14, 255);
  env^.ambient.color := ColorCreate(12, 14, 24, 255);
  env^.tonemap.mode := R3D_TONEMAP_ACES;

  env^.bloom.mode := R3D_BLOOM_MIX;
  env^.bloom.intensity := 0.04;

  env^.volumetricFog.enabled := True;
  env^.volumetricFog.scatteringDensity := 0.02;
  env^.volumetricFog.absorptionDensity := 0.01;
  env^.volumetricFog.stepSize := 0.3;

  // ========================================
  // SCENE GEOMETRY
  // ========================================
  ground := R3D_GenMeshPlane(80, 80, 1, 1);
  groundMat := R3D_GetDefaultMaterial();
  groundMat.albedo.color := ColorCreate(70, 70, 75, 255);
  groundMat.orm.roughness := 0.5;

  pillar := R3D_GenMeshCube(0.6, 4.0, 0.6);
  pillarMat := R3D_GetDefaultMaterial();
  pillarMat.albedo.color := ColorCreate(200, 195, 185, 255);
  pillarMat.orm.roughness := 0.7;

  // Instanced pillars
  pillars := R3D_LoadInstanceBuffer(GRID * GRID, R3D_INSTANCE_POSITION);
  pillarPositions := PVector3(R3D_MapInstances(pillars, R3D_INSTANCE_POSITION, False));
  for i := 0 to (GRID * GRID) - 1 do
  begin
    pillarPositions[i] := Vector3Create(
      ((i mod GRID) - (GRID div 2)) * 5.0 + 2.5,
      1.5,
      ((i div GRID) - (GRID div 2)) * 5.0 + 2.5
    );
  end;
  R3D_UnmapInstances(pillars, R3D_INSTANCE_POSITION);

  // ========================================
  // OMNI LIGHTS & BULBS
  // ========================================
  for i := 0 to MAX_LIGHTS - 1 do
  begin
    color := ColorFromHSV(GetRandomValue(0, 360), 0.6, 1.0);
    lights[i] := R3D_CreateOmniLight(Vector3Zero(), 5.0, color, 2.0);
    lights[i].fogEnergy := 0.5;
    lightSeeds[i] := Vector3Create(
      GetRandomValue(0, 1000),
      GetRandomValue(0, 1000),
      GetRandomValue(0, 1000)
    );
  end;

  bulb := R3D_GenMeshSphere(0.08, 8, 16);
  bulbMat := R3D_GetDefaultMaterial();
  bulbMat.unlit := True;

  bulbs := R3D_LoadInstanceBuffer(MAX_LIGHTS, R3D_INSTANCE_POSITION or R3D_INSTANCE_COLOR);

  // ========================================
  // SHADOW CASTERS
  // ========================================
  moon := R3D_CreateDirLight(Vector3Create(0.4, -1, 0.3), ColorCreate(120, 140, 200, 255), 0.3);
  moonShadow := R3D_LoadShadowMap(R3D_LIGHT_DIR);

  spot := R3D_CreateSpotLight(Vector3Create(0, 12, 0), Vector3Create(0, -1, 0), 40.0, ColorCreate(255, 230, 190, 255), 6.0);
  spot.outerCutOff := 18.0;   // Cone angle, in degrees
  spot.innerCutOff := 12.0;   // Full intensity inside this angle
  spot.fogEnergy := 2.0;
  spotShadow := R3D_LoadShadowMap(R3D_LIGHT_SPOT);

  // ========================================
  // SETTINGS & CAMERA
  // ========================================
  orbit.target := Vector3Create(0, 1, 0);
  orbit.distance := 24;
  orbit.yaw := 35;
  orbit.pitch := 25;
  orbit.autoSpeed := 4;

  // ========================================
  // MAIN LOOP
  // ========================================
  while not WindowShouldClose() do
  begin
    camera := OrbitCamera_Update(@orbit);

    if animate then
      time_val := time_val + GetFrameTime();

    // Move the lights along smooth pseudo-random paths
    bulbPositions := PVector3(R3D_MapInstances(bulbs, R3D_INSTANCE_POSITION, True));
    bulbColors := PColor(R3D_MapInstances(bulbs, R3D_INSTANCE_COLOR, True));

    for i := 0 to lightCount - 1 do
    begin
      s := lightSeeds[i];
      lights[i].position := Vector3Create(
        28.0 * Sin(0.05 * time_val + s.x),
        0.6 + 1.5 * (0.5 + 0.5 * Sin(0.7 * time_val + s.y)),
        28.0 * Sin(0.04 * time_val + s.z)
      );
      lights[i].range := lightRange;
      lights[i].energy := lightEnergy;

      bulbPositions[i] := lights[i].position;
      bulbColors[i] := lights[i].color;
    end;
    R3D_UnmapInstances(bulbs, R3D_INSTANCE_POSITION or R3D_INSTANCE_COLOR);

    // The spot sweeps the scene like a searchlight
    spot.direction := Vector3Normalize(Vector3Create(
      8.0 * Cos(0.3 * time_val),
      -12.0,
      8.0 * Sin(0.3 * time_val)
    ));

    moonShadow.softness := softness;
    spotShadow.softness := softness;

    env^.volumetricFog.enabled := fog;
    env^.volumetricFog.scatteringDensity := fogDensity;

    BeginDrawing();
      R3D_Begin(camera);

        // Shadow casters
        if moonOn then
          R3D_PushLightEx(moon, moonShadow, True);
        if spotOn then
          R3D_PushLightEx(spot, spotShadow, True);

        // Omni lights without shadows
        for i := 0 to lightCount - 1 do
          R3D_PushLight(lights[i]);

        R3D_DrawMesh(ground, groundMat, Vector3Zero(), 1.0);
        R3D_DrawMeshInstanced(pillar, pillarMat, pillars, GRID * GRID);
        R3D_DrawMeshInstanced(bulb, bulbMat, bulbs, lightCount);

      R3D_End();

      // ========================================
      // UI PANEL
      // ========================================
      UI_Begin('LIGHTS');
        UI_Section('Omni lights');
        UI_SliderInt('Count', @lightCount, 0, MAX_LIGHTS);
        UI_Slider('Range', @lightRange, 1.0, 15.0);
        UI_Slider('Energy', @lightEnergy, 0.0, 10.0);
        UI_Toggle('Animate', @animate);

        UI_Section('Shadow casters');
        UI_Toggle('Moon (directional)', @moonOn);
        UI_Toggle('Searchlight (spot)', @spotOn);
        UI_Slider('Shadow softness', @softness, 0.0, 8.0);

        UI_Section('Volumetric fog');
        UI_Toggle('Enabled', @fog);
        UI_Slider('Density', @fogDensity, 0.0, 0.1);
      UI_End();

    EndDrawing();
  end;

  // ========================================
  // CLEANUP
  // ========================================
  R3D_UnloadShadowMap(spotShadow);
  R3D_UnloadShadowMap(moonShadow);
  R3D_UnloadInstanceBuffer(bulbs);
  R3D_UnloadInstanceBuffer(pillars);
  R3D_UnloadMesh(bulb);
  R3D_UnloadMesh(pillar);
  R3D_UnloadMesh(ground);
  R3D_Close();

  CloseWindow();
end.
