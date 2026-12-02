program user_shaders;

{$mode objfpc}{$H+}

uses
  SysUtils, Math, raylib, raymath, r3d, common;

const
  RESOURCES_PATH = 'resources/';

var
  // Environment & Sky
  env: PR3D_Environment;
  skyShader: PR3D_SkyShader;
  sky: TR3D_Cubemap;
  ambient: TR3D_AmbientMap;

  // Lighting
  sun: TR3D_Light;
  sunShadow: TR3D_ShadowMap;

  // Geometry & Materials
  seaFloor, island, water: TR3D_Mesh;
  sandMat, seaFloorMat, waterMat: TR3D_Material;

  // Surface Shaders
  dissolve: PR3D_SurfaceShader;
  helmet: TR3D_Model;
  i: Integer;

  // Decal
  caustics: TR3D_Decal;

  // Screen Shaders
  outline, film: PR3D_ScreenShader;

  // Settings
  hour, waveHeight, dissolveAmount: Single;
  skyDirty, autoDissolve, causticsOn, outlineOn, filmOn: Boolean;

  // Camera & Loop vars
  orbit: TOrbitCamera;
  camera: TCamera3D;
  time_val, angle: Single;
  toSun: TVector3;

begin
  InitWindow(1280, 720, '[r3d] - User shaders');
  SetTargetFPS(60);

  R3D_Init();
  env := R3D_GetEnvironment(nil);
  R3D_SetAntiAliasingMode(nil, R3D_ANTI_ALIASING_MODE_FXAA);

  env^.tonemap.mode := R3D_TONEMAP_ACES;
  env^.bloom.mode := R3D_BLOOM_MIX;
  env^.bloom.intensity := 0.03;

  // ========================================
  // SKY SHADER
  // ========================================
  skyShader := R3D_LoadSkyShader(RESOURCES_PATH + 'shaders/sky.glsl');
  sky := R3D_GenCustomSky(256, skyShader);
  ambient := R3D_GenAmbientMap(sky, R3D_AMBIENT_ILLUMINATION or R3D_AMBIENT_REFLECTION);

  env^.background.sky := sky;
  env^.ambient.map := ambient;

  sun := R3D_CreateDirLight(Vector3Create(0, -1, 0), WHITE, 3.0);
  sunShadow := R3D_LoadShadowMap(R3D_LIGHT_DIR);

  // ========================================
  // ISLAND & SEA FLOOR
  // ========================================
  seaFloor := R3D_GenMeshPlane(160, 160, 1, 1);
  island := R3D_GenMeshCylinderEx(4.0, 2.6, 2.3, 48, 1, False, True);

  sandMat := R3D_GetDefaultMaterial();
  sandMat.albedo.color := ColorCreate(215, 190, 140, 255);

  seaFloorMat := sandMat;
  seaFloorMat.albedo.color := ColorCreate(120, 115, 95, 255);

  // ========================================
  // SURFACE SHADER: WATER
  // ========================================
  water := R3D_GenMeshPlane(160, 160, 320, 320);
  waterMat := R3D_GetDefaultMaterial();
  waterMat.transparencyMode := R3D_TRANSPARENCY_BLEND;
  waterMat.shader := R3D_LoadSurfaceShader(RESOURCES_PATH + 'shaders/water.glsl');

  // ========================================
  // SURFACE SHADER: DISSOLVE
  // ========================================
  dissolve := R3D_LoadSurfaceShader(RESOURCES_PATH + 'shaders/dissolve.glsl');
  helmet := R3D_LoadModel(RESOURCES_PATH + 'models/DamagedHelmet.glb');

  for i := 0 to helmet.materialCount - 1 do
    helmet.materials[i].shader := dissolve;

  // ========================================
  // DECAL SHADER: CAUSTICS
  // ========================================
  caustics := R3D_DECAL_BASE;
  caustics.applyColor := False;
  caustics.uvScale := Vector2Create(100, 100);
  caustics.shader := R3D_LoadSurfaceShader(RESOURCES_PATH + 'shaders/caustics.glsl');

  // ========================================
  // SCREEN SHADERS
  // ========================================
  outline := R3D_LoadScreenShader(RESOURCES_PATH + 'shaders/outline.glsl');
  film := R3D_LoadScreenShader(RESOURCES_PATH + 'shaders/film.glsl');

  // ========================================
  // SETTINGS INITIALIZATION
  // ========================================
  hour := 9.0;
  skyDirty := True;
  waveHeight := 0.15;
  dissolveAmount := 0.0;
  autoDissolve := True;
  causticsOn := True;
  outlineOn := False;
  filmOn := True;

  orbit.target := Vector3Create(0, 0.8, 0);
  orbit.distance := 8;
  orbit.yaw := 20;
  orbit.pitch := 12;
  orbit.autoSpeed := 5;
  orbit.maxDistance := 30;

  // ========================================
  // MAIN LOOP
  // ========================================
  while not WindowShouldClose() do
  begin
    camera := OrbitCamera_Update(@orbit);
    time_val := GetTime(); // Переименовано из 'time' во избежание конфликта с системной функцией

    // The sun turns around the island from 6h (east) to 18h (west)
    angle := (hour - 6.0) / 12.0 * PI;
    toSun := Vector3Normalize(Vector3Create(Cos(angle), Sin(angle), 0.35));

    if skyDirty then
    begin
      // Uniforms are set by name and address (pointer)
      R3D_SetSkyShaderUniform(skyShader, 'u_sun_dir', @toSun);
      R3D_UpdateCustomSky(@sky, skyShader);
      R3D_UpdateAmbientMap(ambient, sky);
      skyDirty := False;
    end;

    sun.direction := Vector3Negate(toSun);

    // A directional shadow covers the view up to 'range'
    sun.range := orbit.distance + 8.0;
    sun.energy := 3.0 * Clamp(toSun.y * 4.0, 0.0, 1.0);
    sun.color := ColorLerp(
      ColorCreate(255, 150, 80, 255),
      ColorCreate(255, 245, 230, 255),
      Clamp(toSun.y * 2.0, 0.0, 1.0)
    );

    if autoDissolve then
      dissolveAmount := 0.5 - 0.5 * Cos(time_val * 0.6);

    // Update surface shader uniforms
    R3D_SetSurfaceShaderUniform(waterMat.shader, 'u_wave_height', @waveHeight);
    R3D_SetSurfaceShaderUniform(dissolve, 'u_amount', @dissolveAmount);

    // A chain is an array of shaders run in order.
    // We pass the address of the shader variable and count 1 (or 0 to disable)
    if outlineOn then
      R3D_SetScreenShaderChain(R3D_SCREEN_SHADER_STAGE_OUTPUT, @outline, 1)
    else
      R3D_SetScreenShaderChain(R3D_SCREEN_SHADER_STAGE_OUTPUT, nil, 0);

    if filmOn then
      R3D_SetScreenShaderChain(R3D_SCREEN_SHADER_STAGE_FINAL, @film, 1)
    else
      R3D_SetScreenShaderChain(R3D_SCREEN_SHADER_STAGE_FINAL, nil, 0);

    BeginDrawing();
      R3D_Begin(camera);

        if sun.energy > 0.0 then
          R3D_PushLightEx(sun, sunShadow, True);

        R3D_DrawMesh(seaFloor, seaFloorMat, Vector3Create(0, -2.0, 0), 1.0);
        R3D_DrawMesh(island, sandMat, Vector3Create(0, -0.9, 0), 1.0); // Generated cylinders are centered
        R3D_DrawModelEx(helmet, Vector3Create(0, 1.1, 0), QuaternionFromEuler(0, 0.25 * time_val, 0), Vector3Create(0.9, 0.9, 0.9));

        // The decal box covers the sea floor, 2 units high around it
        if causticsOn then
          R3D_DrawDecalEx(caustics, Vector3Create(0, -2.0, 0), QuaternionIdentity(), Vector3Create(160, 2, 160));

        R3D_DrawMesh(water, waterMat, Vector3Create(0, -0.3, 0), 1.0);

      R3D_End();

      // ========================================
      // UI PANEL
      // ========================================
      UI_Begin('USER SHADERS');
        UI_Section('Sky shader');
        skyDirty := skyDirty or UI_Slider('Hour', @hour, 4.5, 19.5);

        UI_Section('Surface shaders');
        UI_Slider('Wave height', @waveHeight, 0.0, 0.5);
        UI_Toggle('Auto dissolve', @autoDissolve);
        if UI_Slider('Dissolve', @dissolveAmount, 0.0, 1.0) then
          autoDissolve := False; // Disable auto if user manually changes it

        UI_Toggle('Caustics decal', @causticsOn);

        UI_Section('Screen shaders');
        UI_Toggle('Outline (output stage)', @outlineOn);
        UI_Toggle('Film (final stage)', @filmOn);
      UI_End();

    EndDrawing();
  end;

  // ========================================
  // CLEANUP
  // ========================================
  // Remove the screen shaders from the chains before unloading them
  R3D_SetScreenShaderChain(R3D_SCREEN_SHADER_STAGE_OUTPUT, nil, 0);
  R3D_SetScreenShaderChain(R3D_SCREEN_SHADER_STAGE_FINAL, nil, 0);

  R3D_UnloadScreenShader(film);
  R3D_UnloadScreenShader(outline);
  R3D_UnloadSurfaceShader(caustics.shader);
  R3D_UnloadSurfaceShader(waterMat.shader);
  R3D_UnloadModel(helmet, True);
  R3D_UnloadSurfaceShader(dissolve);
  R3D_UnloadSkyShader(skyShader);
  R3D_UnloadShadowMap(sunShadow);
  R3D_UnloadAmbientMap(ambient);
  R3D_UnloadCubemap(sky);
  R3D_UnloadMesh(water);
  R3D_UnloadMesh(island);
  R3D_UnloadMesh(seaFloor);

  R3D_Close();
  CloseWindow();
end.
