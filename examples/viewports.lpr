program viewports;

{$mode objfpc}{$H+}

uses
  SysUtils, Math, raylib, raymath, r3d, common;

const
  BUILDINGS_ = 144;

// ========================================
// HELPERS
// ========================================

{ Pushes the scene, called by every view }
procedure DrawScene(const cube: TR3D_Mesh; const buildingMat: TR3D_Material;
  const buildings: TR3D_InstanceBuffer; const ground: TR3D_Mesh;
  const groundMat: TR3D_Material; const drone: TR3D_Mesh;
  const droneMat: TR3D_Material; const sun: TR3D_Light;
  const sunShadow: TR3D_ShadowMap; const droneLight: TR3D_Light);
begin
  R3D_PushLightEx(sun, sunShadow, True);
  R3D_PushLight(droneLight);
  R3D_DrawMesh(ground, groundMat, Vector3Zero(), 1.0);
  R3D_DrawMeshInstanced(cube, buildingMat, buildings, BUILDINGS_);
  R3D_DrawMesh(drone, droneMat, droneLight.position, 1.0);
end;

// ========================================
// PROGRAM
// ========================================

var
  // Viewports & Textures
  env: PR3D_Environment;
  rightView, minimapView: PR3D_Viewport;
  minimap: TRenderTexture;
  emptyTex: TRenderTexture; // Для передачи нулевого RenderTexture в R3D_BeginPro

  // Environment & Lighting
  skyParams: TR3D_ProceduralSky;
  sky: TR3D_Cubemap;
  ambient: TR3D_AmbientMap;
  mapBackground: TR3D_EnvBackground;
  sun: TR3D_Light;
  sunShadow: TR3D_ShadowMap;

  // Scene Geometry
  ground: TR3D_Mesh;
  groundMat: TR3D_Material;
  cube: TR3D_Mesh;
  buildingMat: TR3D_Material;
  buildings: TR3D_InstanceBuffer;
  positions: PVector3;
  scales: PVector3;
  colors: PColor;
  drone: TR3D_Mesh;
  droneMat: TR3D_Material;
  droneLight: TR3D_Light;

  // Cameras
  chaseCam, mapCam: TR3D_Camera; // Тип TR3D_Camera из библиотеки r3d
  orbit: TOrbitCamera;
  orbitCam: TCamera3D;

  // State & Loop vars
  split, showMap: Boolean;
  time_val, w, h, height: Single;
  i: Integer;
  ahead, back: TVector3;
  source, dest: TRectangle;

begin
  InitWindow(1280, 720, '[r3d] - Viewports');
  SetTargetFPS(60);

  R3D_Init();
  env := R3D_GetEnvironment(nil);
  R3D_SetAntiAliasingMode(nil, R3D_ANTI_ALIASING_MODE_FXAA);

  // Инициализация пустой текстуры для R3D_BeginPro (аналог (RenderTexture){0} в C)
  FillChar(emptyTex, SizeOf(emptyTex), 0);

  // ========================================
  // EXTRA VIEWPORTS
  // ========================================
  rightView := R3D_LoadViewport(GetMonitorWidth(GetCurrentMonitor()), GetMonitorHeight(GetCurrentMonitor()));
  R3D_SetAntiAliasingMode(rightView, R3D_ANTI_ALIASING_MODE_FXAA);

  minimapView := R3D_LoadViewport(256, 256);
  minimap := LoadRenderTexture(256, 256);

  // ========================================
  // SCENE & ENVIRONMENT
  // ========================================
  FillChar(skyParams, SizeOf(skyParams), 0);
  skyParams.skyTopColor := ColorCreate(50, 100, 185, 255);
  skyParams.skyHorizonColor := ColorCreate(185, 205, 225, 255);
  skyParams.groundHorizonColor := skyParams.skyHorizonColor;
  skyParams.groundBottomColor := ColorCreate(90, 95, 100, 255);

  sky := R3D_GenProceduralSky(512, skyParams);
  ambient := R3D_GenAmbientMap(sky, R3D_AMBIENT_ILLUMINATION or R3D_AMBIENT_REFLECTION);

  env^.background.sky := sky;
  env^.ambient.map := ambient;
  env^.tonemap.mode := R3D_TONEMAP_AGX;
  env^.bloom.mode := R3D_BLOOM_MIX;

  // Each viewport has its own environment
  R3D_SetEnvironment(rightView, env);
  R3D_SetEnvironment(minimapView, env);

  // Настройка фона и отключение bloom для миникарты
  mapBackground := R3D_ENV_BACKGROUND_BASE; // Или FillChar + ручная инициализация, если макрос недоступен
  mapBackground.color := ColorCreate(40, 45, 50, 255);
  R3D_SetBackground(minimapView, mapBackground);
  R3D_SetBloom(minimapView, R3D_ENV_BLOOM_BASE);

  // Lights
  sun := R3D_CreateDirLight(Vector3Create(-1, -2, -0.5), WHITE, 2.5);
  sunShadow := R3D_LoadShadowMap(R3D_LIGHT_DIR);

  // Ground
  ground := R3D_GenMeshPlane(1000, 1000, 1, 1);
  groundMat := R3D_GetDefaultMaterial();
  groundMat.albedo.color := ColorCreate(90, 95, 100, 255);

  // Buildings (Instanced)
  cube := R3D_GenMeshCube(1, 1, 1);
  buildingMat := R3D_GetDefaultMaterial();
  buildingMat.orm.roughness := 0.6;

  buildings := R3D_LoadInstanceBuffer(BUILDINGS_, R3D_INSTANCE_POSITION or R3D_INSTANCE_SCALE or R3D_INSTANCE_COLOR);
  positions := PVector3(R3D_MapInstances(buildings, R3D_INSTANCE_POSITION, False));
  scales := PVector3(R3D_MapInstances(buildings, R3D_INSTANCE_SCALE, False));
  colors := PColor(R3D_MapInstances(buildings, R3D_INSTANCE_COLOR, False));

  for i := 0 to BUILDINGS_ - 1 do
  begin
    height := GetRandomValue(2, 12);
    positions[i] := Vector3Create((i mod 12 - 5.5) * 6.0, height / 2.0, (i div 12 - 5.5) * 6.0);
    scales[i] := Vector3Create(4.0, height, 4.0);
    colors[i] := ColorFromHSV(GetRandomValue(180, 240), 0.15, GetRandomValue(55, 90) / 100.0);
  end;
  R3D_UnmapInstances(buildings, R3D_INSTANCE_POSITION or R3D_INSTANCE_SCALE or R3D_INSTANCE_COLOR);

  // Drone
  drone := R3D_GenMeshSphere(0.4, 16, 32);
  droneMat := R3D_GetDefaultMaterial();
  droneMat.emission.color := ORANGE;
  droneMat.emission.energy := 3.0;
  droneLight := R3D_CreateOmniLight(Vector3Zero(), 20.0, ORANGE, 6.0);

  // ========================================
  // CAMERAS
  // ========================================
  chaseCam := R3D_CAMERA_BASE; // Убедитесь, что этот макрос/константа есть в r3d.pas

  orbit.distance := 55;
  orbit.yaw := 30;
  orbit.pitch := 35;
  orbit.autoSpeed := 5;

  mapCam := R3D_CAMERA_BASE;
  mapCam.projection := R3D_PROJECTION_ORTHOGRAPHIC;
  mapCam.fovy := 80.0;
  mapCam.position := Vector3Create(0, 60, 0);
  R3D_CameraLookAt(@mapCam, Vector3Zero(), Vector3Create(0, 0, -1));

  split := True;
  showMap := True;

  // ========================================
  // MAIN LOOP
  // ========================================
  while not WindowShouldClose() do
  begin
    time_val := GetTime(); // Переименовано из 'time' во избежание конфликта с системной функцией

    // The drone flies above the roofs
    droneLight.position := Vector3Create(
      30.0 * Sin(0.21 * time_val),
      14.0 + Sin(time_val),
      24.0 * Sin(0.34 * time_val)
    );

    // Chase camera: behind and above the drone, looking at it
    ahead := Vector3Create(
      30.0 * Sin(0.21 * (time_val + 1.0)),
      14.0,
      24.0 * Sin(0.34 * (time_val + 1.0))
    );
    back := Vector3Normalize(Vector3Subtract(droneLight.position, ahead));
    chaseCam.position := Vector3Add(
      droneLight.position,
      Vector3Add(Vector3Scale(back, 8.0), Vector3Create(0, 4.0, 0))
    );
    R3D_CameraLookAt(@chaseCam, droneLight.position, Vector3Create(0, 1, 0));

    orbitCam := OrbitCamera_Update(@orbit);

    w := GetScreenWidth();
    h := GetScreenHeight();

    // 1. The minimap is rendered first, into its texture
    if showMap then
    begin
      R3D_BeginPro(minimapView, mapCam, minimap, RectangleCreate(0, 0, 0, 0));
        DrawScene(cube, buildingMat, buildings, ground, groundMat, drone, droneMat, sun, sunShadow, droneLight);
      R3D_End();
    end;

    BeginDrawing();
      ClearBackground(BLACK);

      // 2. Left (or full screen): the chase camera, in the default viewport
      R3D_BeginPro(nil, chaseCam, emptyTex, RectangleCreate(0, 0, IfThen(split, w / 2.0, w), h));
        DrawScene(cube, buildingMat, buildings, ground, groundMat, drone, droneMat, sun, sunShadow, droneLight);
      R3D_End();

      // 3. Right: the orbit camera, in its own viewport
      if split then
      begin
        R3D_BeginPro(rightView, R3D_CameraFromRL(orbitCam), emptyTex, RectangleCreate(w / 2.0, 0, w / 2.0, h));
          DrawScene(cube, buildingMat, buildings, ground, groundMat, drone, droneMat, sun, sunShadow, droneLight);
        R3D_End();

        // Разделительная линия
        DrawLine(Round(w / 2.0), 0, Round(w / 2.0), Round(h), BLACK);
      end;

      // 4. Draw minimap texture on screen (Render textures are stored upside down in OpenGL)
      if showMap then
      begin
        source := RectangleCreate(0, 0, minimap.texture.width, -minimap.texture.height);
        dest := RectangleCreate(w - 266, h - 266, 266, 266); // Исправлено на 266 для соответствия C-коду (256 + 2*5 отступ)
        // В C-коде dest = {w - 266, h - 266, 256, 256}, оставим как в оригинале:
        dest := RectangleCreate(w - 266, h - 266, 256, 256);

        DrawTexturePro(minimap.texture, source, dest, Vector2Zero(), 0, WHITE);
        DrawRectangleLinesEx(dest, 2, RAYWHITE);
      end;

      // 5. UI Panel
      UI_Begin('VIEWPORTS');
        UI_Toggle('Split screen', @split);
        UI_Toggle('Minimap', @showMap);
      UI_End();

    EndDrawing();
  end;

  // ========================================
  // CLEANUP
  // ========================================
  UnloadRenderTexture(minimap);
  R3D_UnloadViewport(minimapView);
  R3D_UnloadViewport(rightView);
  R3D_UnloadShadowMap(sunShadow);
  R3D_UnloadInstanceBuffer(buildings);
  R3D_UnloadMesh(drone);
  R3D_UnloadMesh(cube);
  R3D_UnloadMesh(ground);
  R3D_UnloadAmbientMap(ambient);
  R3D_UnloadCubemap(sky);
  R3D_Close();

  CloseWindow();
end.
