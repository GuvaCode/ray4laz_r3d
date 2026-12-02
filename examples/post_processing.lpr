program post_processing;

{$mode objfpc}{$H+}

uses
  SysUtils, Math, raylib, raymath, r3d, common;

const
  NEON_COUNT = 10;
  RESOURCES_PATH = 'resources/';

var
  // Environment & Scene
  env: PR3D_Environment;
  helmet: TR3D_Model;
  floor: TR3D_Mesh;
  floorMat: TR3D_Material;
  tube: TR3D_Mesh;

  // Neon tubes arrays
  neonMats: array[0..NEON_COUNT - 1] of TR3D_Material;
  neonLights: array[0..NEON_COUNT - 1] of TR3D_Light;
  neonPositions: array[0..NEON_COUNT - 1] of TVector3;

  // Spotlight
  spot: TR3D_Light;
  spotShadow: TR3D_ShadowMap;

  // UI Settings (stored as Integer for UI_Combo compatibility)
  bloomMode: Integer = Ord(R3D_BLOOM_MIX);
  bloomIntensity: Single = 0.06;
  bloomThreshold: Single = 0.0;
  bloomLevels: Single = 0.6;

  dof: Boolean = True;
  focusDistance: Single = 5.0;
  focusScale: Single = 1.5;
  maxBlur: Single = 16.0;

  autoExposure: Boolean = False;
  exposure: Single = 1.0;
  tonemap: Integer = Ord(R3D_TONEMAP_AGX);

  brightness: Single = 1.0;
  contrast: Single = 1.05;
  saturation: Single = 1.1;

  aaMode: Integer = Ord(R3D_ANTI_ALIASING_MODE_SMAA);
  renderScale: Single = 1.0;
  upscale: Integer = Ord(R3D_UPSCALE_BICUBIC);

  // Camera & Loop vars
  orbit: TOrbitCamera;
  camera: TCamera3D;
  time_val: Single;
  i: Integer;
  angle, radius: Single;
  color: TColor;

begin
  InitWindow(1280, 720, '[r3d] - Post-processing');
  SetTargetFPS(60);

  R3D_Init();
  env := R3D_GetEnvironment(nil);
  R3D_SetTextureFilter(TEXTURE_FILTER_ANISOTROPIC_8X);

  env^.background.color := ColorCreate(4, 4, 8, 255);
  env^.ambient.color := ColorCreate(10, 10, 16, 255);
  env^.ssr.enabled := True;

  // ========================================
  // SCENE: Helmet, neon tubes, glossy floor
  // ========================================
  helmet := R3D_LoadModel(RESOURCES_PATH + 'models/DamagedHelmet.glb');

  floor := R3D_GenMeshPlane(60, 60, 1, 1);
  floorMat := R3D_GetDefaultMaterial();
  floorMat.albedo.color := ColorCreate(70, 70, 78, 255);
  floorMat.orm.roughness := 0.2;

  tube := R3D_GenMeshCylinder(0.06, 3.0, 16);

  for i := 0 to NEON_COUNT - 1 do
  begin
    angle := 2.0 * Pi * i / NEON_COUNT;

    // C: (i % 2) ? 7.0f : 4.0f
    if (i mod 2) <> 0 then
      radius := 7.0
    else
      radius := 4.0;

    // C: ColorFromHSV(190.0f + 130.0f * (i % 3) / 2.0f, 0.8f, 1.0f)
    color := ColorFromHSV(190.0 + 130.0 * (i mod 3) / 2.0, 0.8, 1.0);

    neonPositions[i] := Vector3Create(radius * Cos(angle), -1.0, radius * Sin(angle));

    neonMats[i] := R3D_GetDefaultMaterial();
    neonMats[i].albedo.color := BLACK;
    neonMats[i].emission.color := color;
    neonMats[i].emission.energy := 8.0;

    // Emission does not light other objects: each tube also holds a light
    neonLights[i] := R3D_CreateOmniLight(
      Vector3Add(neonPositions[i], Vector3Create(0, 1.5, 0)),
      8.0, color, 3.0
    );
  end;

  // Spotlight above the helmet
  spot := R3D_CreateSpotLight(
    Vector3Create(0, 6, 2),
    Vector3Create(0, -6, -2),
    15.0, ColorCreate(255, 235, 210, 255), 8.0
  );
  spot.outerCutOff := 25.0;
  spot.innerCutOff := 15.0;
  spotShadow := R3D_LoadShadowMap(R3D_LIGHT_SPOT);
  spotShadow.softness := 3.0;

  // ========================================
  // CAMERA SETTINGS
  // ========================================
  orbit.target := Vector3Create(0, 0, 0);
  orbit.distance := 5.0;
  orbit.yaw := 20.0;
  orbit.pitch := 8.0;
  orbit.autoSpeed := 6.0;

  // ========================================
  // MAIN LOOP
  // ========================================
  while not WindowShouldClose() do
  begin
    camera := OrbitCamera_Update(@orbit);
    time_val := GetTime(); // Переименовано из 'time', так как Time - системная функция Pascal

    // --- Apply UI settings to Environment ---
    env^.bloom.mode := TR3D_Bloom(bloomMode);
    env^.bloom.intensity := bloomIntensity;
    env^.bloom.threshold := bloomThreshold;
    env^.bloom.levels := bloomLevels;

    if dof then
      env^.dof.mode := R3D_DOF_ENABLED
    else
      env^.dof.mode := R3D_DOF_DISABLED;

    env^.dof.focusPoint := focusDistance;
    env^.dof.focusScale := focusScale;
    env^.dof.maxBlurSize := maxBlur;

    env^.autoExposure.enabled := autoExposure;
    env^.tonemap.exposure := exposure;
    env^.tonemap.mode := TR3D_Tonemap(tonemap);

    env^.colorGrading.brightness := brightness;
    env^.colorGrading.contrast := contrast;
    env^.colorGrading.saturation := saturation;

    // Viewport settings (NULL is the default viewport)
    R3D_SetAntiAliasingMode(nil, TR3D_AntiAliasingMode(aaMode));
    R3D_SetRenderScale(nil, renderScale);
    R3D_SetUpscaleMode(nil, TR3D_UpscaleMode(upscale));

    BeginDrawing();
      R3D_Begin(camera);

        R3D_PushLightEx(spot, spotShadow, True);

        for i := 0 to NEON_COUNT - 1 do
        begin
          R3D_PushLight(neonLights[i]);
          R3D_DrawMesh(tube, neonMats[i], neonPositions[i], 1.0);
        end;

        R3D_DrawMesh(floor, floorMat, Vector3Create(0, -1.0, 0), 1.0);

        // Animated helmet
        R3D_DrawModelEx(
          helmet,
          Vector3Create(0, 0.1 * Sin(time_val), 0),
          QuaternionFromEuler(0, 0.3 * time_val, 0),
          Vector3One()
        );

      R3D_End();

      // ========================================
      // UI PANEL
      // ========================================
      UI_Begin('POST-PROCESSING');
        UI_Section('Bloom');
        UI_Combo('Mode', @bloomMode, 'Disabled;Mix;Additive;Screen');
        UI_Slider('Intensity', @bloomIntensity, 0.0, 0.3);
        UI_Slider('Threshold', @bloomThreshold, 0.0, 4.0);
        UI_Slider('Spread', @bloomLevels, 0.0, 1.0);

        UI_Section('Depth of field');
        UI_Toggle('Enabled', @dof);
        UI_Slider('Focus distance', @focusDistance, 0.5, 15.0);
        UI_Slider('Focus depth', @focusScale, 0.1, 5.0);
        UI_Slider('Max blur', @maxBlur, 0.0, 30.0);

        UI_Section('Exposure and color');
        UI_Toggle('Auto exposure', @autoExposure);
        UI_Slider('Exposure', @exposure, 0.1, 4.0);
        UI_Combo('Tonemap', @tonemap, 'Linear;Reinhard;Filmic;ACES;AgX');
        UI_Slider('Brightness', @brightness, 0.5, 1.5);
        UI_Slider('Contrast', @contrast, 0.5, 1.5);
        UI_Slider('Saturation', @saturation, 0.0, 2.0);

        UI_Section('Output');
        UI_Combo('Anti-aliasing', @aaMode, 'None;FXAA;SMAA');
        UI_Slider('Render scale', @renderScale, 0.25, 1.0);
        UI_Combo('Upscale', @upscale, 'Nearest;Linear;Bicubic;Lanczos');
      UI_End();

    EndDrawing();
  end;

  // ========================================
  // CLEANUP
  // ========================================
  R3D_UnloadShadowMap(spotShadow);
  R3D_UnloadModel(helmet, True);
  R3D_UnloadMesh(tube);
  R3D_UnloadMesh(floor);
  R3D_Close();

  CloseWindow();
end.
