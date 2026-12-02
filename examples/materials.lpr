program materials;

{$mode objfpc}{$H+}

uses
  SysUtils, Math, raylib, raymath, r3d, common;

const
  ENV_COUNT = 4;
  COLUMNS   = 5;
  RESOURCES_PATH = 'resources/';

var
  // Environment & Models
  env: PR3D_Environment;
  panoramas: array[0..2] of String;
  skies: array[0..ENV_COUNT - 1] of TR3D_Cubemap;
  ambients: array[0..ENV_COUNT - 1] of TR3D_AmbientMap;
  helmet: TR3D_Model;
  sphere: TR3D_Mesh;

  // Settings
  skyIndex: Integer = 0;
  skyBlur: Single = 0.0;
  ambientEnergy: Single = 1.0;
  exposure: Single = 1.0;
  tonemap: Integer = Ord(R3D_TONEMAP_AGX);
  hue: Single = 10.0;
  specular: Single = 0.5;
  glassOpacity: Single = 0.25;
  rotate: Boolean = True;
  rotation: Single = 0.0;

  // Camera & Loop vars
  orbit: TOrbitCamera;
  camera: TCamera3D;
  i, x: Integer;
  roughness: Single;
  position: TVector3;
  metal, plastic, glass: TR3D_Material;

  // Примечание: TR3D_ProceduralSky предполагается объявленным в модуле r3d.
  // Если его там нет, используйте запись с полями groundEnergy, skyEnergy, sunEnergy и т.д.
  pSky: TR3D_ProceduralSky;

begin
  InitWindow(1280, 720, '[r3d] - Materials');
  SetTargetFPS(60);

  R3D_Init();
  env := R3D_GetEnvironment(nil);
  R3D_SetAntiAliasingMode(nil, R3D_ANTI_ALIASING_MODE_SMAA);
  R3D_SetTextureFilter(TEXTURE_FILTER_ANISOTROPIC_8X);

  panoramas[0] := RESOURCES_PATH + 'panorama/indoor.hdr';
  panoramas[1] := RESOURCES_PATH + 'panorama/outdoor.hdr';
  panoramas[2] := RESOURCES_PATH + 'panorama/sky.hdr';

  // ========================================
  // ENVIRONMENTS
  // ========================================
  for i := 0 to ENV_COUNT - 1 do
  begin
    // Инициализация параметров процедурного неба (аналог R3D_PROCEDURAL_SKY_BASE)
    FillChar(pSky, SizeOf(pSky), 0);
    pSky.groundEnergy := 1.5;
    pSky.skyEnergy := 3.0;
    pSky.sunEnergy := 6.0;

    if i < 3 then
      skies[i] := R3D_LoadCubemap(PChar(panoramas[i]), R3D_CUBEMAP_LAYOUT_AUTO_DETECT)
    else
      skies[i] := R3D_GenProceduralSky(1024, pSky);

    ambients[i] := R3D_GenAmbientMap(skies[i], R3D_AMBIENT_ILLUMINATION or R3D_AMBIENT_REFLECTION);
  end;

  // ========================================
  // MODELS
  // ========================================
  helmet := R3D_LoadModel(RESOURCES_PATH + 'models/DamagedHelmet.glb');
  sphere := R3D_GenMeshSphere(0.45, 64, 64);

  // ========================================
  // SETTINGS & CAMERA
  // ========================================
  orbit.target := Vector3Create(-0.5, 0, 0);
  orbit.distance := 7.5;
  orbit.yaw := 0;
  orbit.pitch := 10;
  orbit.autoSpeed := 0;

  // ========================================
  // MAIN LOOP
  // ========================================
  while not WindowShouldClose() do
  begin
    camera := OrbitCamera_Update(@orbit);

    if rotate then
      rotation := rotation + 20.0 * GetFrameTime();

    // Применение настроек окружения
    env^.background.sky := skies[skyIndex];
    env^.background.skyBlur := skyBlur;
    env^.ambient.map := ambients[skyIndex];
    env^.ambient.energy := ambientEnergy;
    env^.tonemap.mode := TR3D_Tonemap(tonemap);
    env^.tonemap.exposure := exposure;

    BeginDrawing();
      R3D_Begin(camera);

        // Отрисовка шлема с вращением
        R3D_DrawModelEx(helmet, Vector3Create(-2.6, 0, 0), QuaternionFromEuler(0, rotation * DEG2RAD, 0), Vector3Create(1.2, 1.2, 1.2));

        // Отрисовка сфер с разными материалами
        for x := 0 to COLUMNS - 1 do
        begin
          roughness := x / (COLUMNS - 1);
          position := Vector3Create(x * 1.1, 0, 0);

          // 1. Металл (верхний ряд)
          metal := R3D_GetDefaultMaterial();
          metal.albedo.color := ColorFromHSV(hue + 30.0, 0.45, 1.0);
          metal.orm.metalness := 1.0;
          metal.orm.roughness := roughness;
          position.y := 1.1;
          R3D_DrawMesh(sphere, metal, position, 1.0);

          // 2. Диэлектрик / Пластик (средний ряд)
          plastic := R3D_GetDefaultMaterial();
          plastic.albedo.color := ColorFromHSV(hue, 0.8, 0.9);
          plastic.orm.roughness := roughness;
          plastic.orm.specular := specular;
          position.y := 0.0;
          R3D_DrawMesh(sphere, plastic, position, 1.0);

          // 3. Стекло (нижний ряд)
          glass := R3D_GetDefaultMaterial();
          glass.transparencyMode := R3D_TRANSPARENCY_BLEND;
          glass.albedo.color := ColorCreate(230, 240, 255, Round(255 * glassOpacity));
          glass.orm.roughness := roughness;
          position.y := -1.1;
          R3D_DrawMesh(sphere, glass, position, 1.0);
        end;

      R3D_End();

      // ========================================
      // UI PANEL
      // ========================================
      UI_Begin('MATERIALS');
        UI_Section('Environment');
        UI_Combo('Sky', @skyIndex, 'Indoor;Outdoor;Sky;Procedural');
        UI_Slider('Sky blur', @skyBlur, 0.0, 1.0);
        UI_Slider('Ambient energy', @ambientEnergy, 0.0, 2.0);

        UI_Section('Camera');
        UI_Combo('Tonemap', @tonemap, 'Linear;Reinhard;Filmic;ACES;AgX');
        UI_Slider('Exposure', @exposure, 0.1, 3.0);

        UI_Section('Spheres');
        UI_Slider('Hue', @hue, 0.0, 360.0);
        UI_Slider('Specular', @specular, 0.0, 1.0);
        UI_Slider('Glass opacity', @glassOpacity, 0.0, 1.0);
        UI_Toggle('Rotate helmet', @rotate);
        UI_Text('Rows: metal, dielectric, glass');
        UI_Text('Roughness grows from left to right');
      UI_End();

    EndDrawing();
  end;

  // ========================================
  // CLEANUP
  // ========================================
  R3D_UnloadModel(helmet, True);
  R3D_UnloadMesh(sphere);

  for i := 0 to ENV_COUNT - 1 do
  begin
    R3D_UnloadAmbientMap(ambients[i]);
    R3D_UnloadCubemap(skies[i]);
  end;

  R3D_Close();
  CloseWindow();
end.
