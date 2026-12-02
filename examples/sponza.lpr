program sponzaP;

{$mode objfpc}{$H+}

uses
  SysUtils, Math, raylib, raymath, r3d, common;

const
  RESOURCES_PATH = 'resources/';

var
  // Environment & Scene
  env: PR3D_Environment;
  sponza: TR3D_Model;
  skyParams: TR3D_ProceduralSky; // Убедитесь, что этот тип объявлен в ваших биндингах r3d
  sky: TR3D_Cubemap;
  ambient: TR3D_AmbientMap;

  // Lighting & Probes
  sun: TR3D_Light;
  sunShadow: TR3D_ShadowMap;
  lightProbe, reflectionProbe: TR3D_Probe; // Убедитесь, что TR3D_Probe и R3D_LoadProbe есть в биндингах

  // Settings
  sunYaw, sunPitch: Single;
  probes, ssao, ssil, ssgi, ssr, fog: Boolean;
  ssaoIntensity, ssgiIntensity: Single;
  debugOutput: Integer; // Переименовано из 'output' во избежание конфликта со стандартным файлом Output в Pascal
  probesDirty: Boolean;

  // Camera & Loop vars
  camera: TCamera3D;
  yawRad, pitchRad: Single;

begin
  InitWindow(1280, 720, '[r3d] - Sponza');
  SetTargetFPS(60);

  R3D_Init();
  env := R3D_GetEnvironment(nil);
  R3D_SetAntiAliasingMode(nil, R3D_ANTI_ALIASING_MODE_SMAA);
  R3D_SetTextureFilter(TEXTURE_FILTER_ANISOTROPIC_8X);

  // ========================================
  // SCENE & ENVIRONMENT
  // ========================================
  sponza := R3D_LoadModel(RESOURCES_PATH + 'models/Sponza.glb');

  // Procedural Sky
  FillChar(skyParams, SizeOf(skyParams), 0);
  skyParams.skyTopColor := ColorCreate(45, 95, 180, 255);
  skyParams.skyHorizonColor := ColorCreate(190, 205, 220, 255);
  skyParams.groundHorizonColor := skyParams.skyHorizonColor;

  sky := R3D_GenProceduralSky(512, skyParams);
  ambient := R3D_GenAmbientMap(sky, R3D_AMBIENT_ILLUMINATION or R3D_AMBIENT_REFLECTION);

  env^.background.sky := sky;
  env^.ambient.map := ambient;
  env^.ambient.energy := 2.0;

  // Auto exposure adapts to the brightness of what is seen
  env^.autoExposure.enabled := True;
  env^.autoExposure.minEV := -2.0;
  env^.autoExposure.maxEV := 2.0;

  env^.tonemap.mode := R3D_TONEMAP_AGX;
  env^.bloom.mode := R3D_BLOOM_MIX;
  env^.bloom.intensity := 0.02;

  // Volumetric fog (light haze)
  env^.volumetricFog.scatteringDensity := 0.004;
  env^.volumetricFog.absorptionDensity := 0.001;
  env^.volumetricFog.scatteringColor := ColorCreate(255, 235, 210, 255);
  env^.volumetricFog.stepSize := 0.3; // Finer than default for clean sun rays

  // Sun light
  sun := R3D_CreateDirLight(Vector3Zero(), ColorCreate(255, 240, 220, 255), 6.0);
  sun.range := 30.0;

  sunShadow := R3D_LoadShadowMap(R3D_LIGHT_DIR);
  sunShadow.softness := 1.5;

  // ========================================
  // PROBES
  // ========================================
  // Примечание: R3D_PROBE_ILLUMINATION и R3D_PROBE_REFLECTION предполагаются
  // объявленными в ваших биндингах r3d (обычно это enum).
  lightProbe := R3D_LoadProbe(R3D_PROBE_ILLUMINATION, False, True);
  lightProbe.position := Vector3Create(0, 3, 0);
  lightProbe.range := 16.0;

  reflectionProbe := R3D_LoadProbe(R3D_PROBE_REFLECTION, False, True);
  reflectionProbe.position := Vector3Create(0, 1.5, 0);
  reflectionProbe.range := 16.0;

  // ========================================
  // SETTINGS INITIALIZATION
  // ========================================
  sunYaw := 20.0;
  sunPitch := 78.0;

  probes := True;
  ssao := True;
  ssil := False;
  ssgi := True;
  ssr := False;

  ssaoIntensity := 1.0;
  ssgiIntensity := 4.0;
  fog := True;

  debugOutput := Ord(R3D_OUTPUT_SCENE);
  probesDirty := True;

  camera.position := Vector3Create(9.5, 1.6, 0.0);
  camera.target := Vector3Create(0.0, 3.8, 0.0);
  camera.up := Vector3Create(0, 1, 0);
  camera.fovy := 60.0;
  camera.projection := CAMERA_PERSPECTIVE;

  // ========================================
  // MAIN LOOP
  // ========================================
  while not WindowShouldClose() do
  begin
    FlyCamera_Update(@camera, 4.0);

    // Calculate sun direction
    yawRad := sunYaw * DEG2RAD;
    pitchRad := sunPitch * DEG2RAD;
    sun.direction := Vector3Create(
      -Cos(pitchRad) * Sin(yawRad),
      -Sin(pitchRad),
      -Cos(pitchRad) * Cos(yawRad)
    );

    // Apply settings to environment
    env^.ssao.enabled := ssao;
    env^.ssao.intensity := ssaoIntensity;
    env^.ssil.enabled := ssil;
    env^.ssgi.enabled := ssgi;
    env^.ssgi.intensity := ssgiIntensity;
    env^.ssr.enabled := ssr;
    env^.volumetricFog.enabled := fog;

    R3D_SetOutputMode(nil, TR3D_OutputMode(debugOutput));

    BeginDrawing();
      R3D_Begin(camera);

        R3D_PushLightEx(sun, sunShadow, True);

        // Probes are captured once, then only when asked (when the sun moves)
        if probes then
        begin
          R3D_PushProbe(lightProbe, probesDirty);
          R3D_PushProbe(reflectionProbe, probesDirty);
          probesDirty := False;
        end;

        R3D_DrawModel(sponza, Vector3Zero(), 1.0);

      R3D_End();

      // ========================================
      // UI PANEL
      // ========================================
      UI_Begin('SPONZA');
        UI_Section('Sun');
        // UI_Slider и UI_Toggle возвращают True, если значение изменилось.
        // Мы используем это для обновления флага probesDirty.
        probesDirty := probesDirty or UI_Slider('Direction', @sunYaw, -180.0, 180.0);
        probesDirty := probesDirty or UI_Slider('Height', @sunPitch, 10.0, 90.0);
        UI_Toggle('Volumetric fog', @fog);

        UI_Section('Indirect lighting');
        probesDirty := probesDirty or UI_Toggle('Probes', @probes);
        UI_Toggle('SSAO', @ssao);
        UI_Slider('SSAO intensity', @ssaoIntensity, 0.0, 3.0);
        UI_Toggle('SSIL', @ssil);
        UI_Toggle('SSGI', @ssgi);
        UI_Slider('SSGI intensity', @ssgiIntensity, 0.0, 8.0);
        UI_Toggle('SSR', @ssr);

        UI_Section('Debug');
        UI_Combo('Show', @debugOutput, 'Scene;Albedo;Normal;ORM;Radiance;Specular;SSAO;SSIL;SSGI;SSR;Bloom;DoF');
      UI_End();

      UI_Hint('Hold the right mouse button to look around, WASD to move');
    EndDrawing();
  end;

  // ========================================
  // CLEANUP
  // ========================================
  R3D_UnloadProbe(reflectionProbe);
  R3D_UnloadProbe(lightProbe);
  R3D_UnloadShadowMap(sunShadow);
  R3D_UnloadAmbientMap(ambient);
  R3D_UnloadCubemap(sky);
  R3D_UnloadModel(sponza, True);
  R3D_Close();

  CloseWindow();
end.
