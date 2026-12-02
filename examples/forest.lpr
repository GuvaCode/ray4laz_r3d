program forest;

{$mode objfpc}{$H+}

uses
  SysUtils, Math, raylib, raymath, r3d, common;

const
  TERRAIN_SIZE    = 120.0;
  TERRAIN_HEIGHT  = 6.0;

  CHUNKS          = 8;
  CHUNK_SIZE      = TERRAIN_SIZE / CHUNKS;
  TREES_PER_CHUNK = 50;
  TREE_COUNT      = CHUNKS * CHUNKS * TREES_PER_CHUNK;

  FIREFLIES_       = 400;
  FIREFLY_LIGHTS  = 64;

// ========================================
// HELPERS
// ========================================

{ Height of the terrain at a world position, read from the same image as the terrain mesh }
function TerrainHeight(const map: TImage; x, z: Single): Single;
var
  u, v: Single;
  x0, z0: Integer;
  fx, fz: Single;
  h00, h10, h01, h11, h: Single;
begin
  u := Clamp((x / TERRAIN_SIZE + 0.5) * (map.width - 1), 0, map.width - 1.001);
  v := Clamp((z / TERRAIN_SIZE + 0.5) * (map.height - 1), 0, map.height - 1.001);

  x0 := Trunc(u);
  z0 := Trunc(v);
  fx := u - x0;
  fz := v - z0;

  h00 := GetImageColor(map, x0, z0).r;
  h10 := GetImageColor(map, x0 + 1, z0).r;
  h01 := GetImageColor(map, x0, z0 + 1).r;
  h11 := GetImageColor(map, x0 + 1, z0 + 1).r;

  h := Lerp(Lerp(h00, h10, fx), Lerp(h01, h11, fx), fz);

  Result := (h / 255.0) * TERRAIN_HEIGHT;
end;

function RandomFloat(min, max: Single): Single;
begin
  Result := min + (max - min) * (GetRandomValue(0, 10000) / 10000.0);
end;

// ========================================
// PROGRAM
// ========================================

var
  // Environment & Lighting
  env: PR3D_Environment;
  skyParams: TR3D_ProceduralSky; // Убедитесь, что этот тип объявлен в вашем r3d.pas
  sky: TR3D_Cubemap;
  ambient: TR3D_AmbientMap;
  moon: TR3D_Light;
  moonShadow: TR3D_ShadowMap;

  // Terrain
  heightmap: TImage;
  terrain: TR3D_Mesh;
  terrainMat: TR3D_Material;

  // Trees
  trunk, leaves: TR3D_Mesh;
  trunkMat, leavesMat: TR3D_Material;
  treeFlags: TR3D_InstanceFlags;
  trunks, leafs: TR3D_InstanceBuffer;

  // Pointers for instance mapping
  pTrunkPos: PVector3;
  pTrunkRot: PQuaternion;
  pTrunkScale: PVector3;
  pTrunkColor: PColor;
  pLeafPos: PVector3;
  pLeafRot: PQuaternion;
  pLeafScale: PVector3;
  pLeafColor: PColor;

  // Fireflies
  glow: TImage;
  glowTexture: TTexture;
  fireflyQuad: TR3D_Mesh;
  fireflyMat: TR3D_Material;
  fireflies: TR3D_InstanceBuffer;
  fireflyHome: array[0..FIREFLIES_ - 1] of TVector3;
  fireflyLights: array[0..FIREFLY_LIGHTS - 1] of TR3D_Light;

  // Camera & Loop vars
  orbit: TOrbitCamera;
  camera: TCamera3D;
  time_val, groundHeight: Single;
  positions: PVector3;

  i, c, t, gx, gz, cx, cz, first: Integer;
  x0, z0, tx, tz, y, s, angle, radius, t_val: Single;
  groupMin, chunkMin: TVector3;
  groupBox, chunkBox: TBoundingBox;

begin
  InitWindow(1280, 720, '[r3d] - Forest');
  SetTargetFPS(60);

  R3D_Init();
  env := R3D_GetEnvironment(nil);
  R3D_SetAntiAliasingMode(nil, R3D_ANTI_ALIASING_MODE_SMAA);

  // ========================================
  // NIGHT ATMOSPHERE
  // ========================================

  // Инициализация параметров процедурного неба (аналог R3D_PROCEDURAL_SKY_BASE)
  FillChar(skyParams, SizeOf(skyParams), 0);
  skyParams.skyTopColor := ColorCreate(4, 8, 22, 255);
  skyParams.skyHorizonColor := ColorCreate(22, 34, 60, 255);
  skyParams.groundHorizonColor := skyParams.skyHorizonColor;
  skyParams.groundBottomColor := ColorCreate(5, 6, 10, 255);
  skyParams.sunDirection := Vector3Create(-0.3, -0.45, -0.5);
  skyParams.sunColor := ColorCreate(200, 215, 255, 255);
  skyParams.sunSize := 1.0 * DEG2RAD;
  skyParams.sunEnergy := 4.0;

  sky := R3D_GenProceduralSky(512, skyParams);
  ambient := R3D_GenAmbientMap(sky, R3D_AMBIENT_ILLUMINATION or R3D_AMBIENT_REFLECTION);

  env^.background.sky := sky;
  env^.ambient.map := ambient;
  env^.ambient.energy := 0.25;

  env^.tonemap.mode := R3D_TONEMAP_ACES;
  env^.bloom.mode := R3D_BLOOM_MIX;
  env^.bloom.intensity := 0.04;
  env^.ssao.enabled := True;

  env^.volumetricFog.enabled := True;
  env^.volumetricFog.scatteringDensity := 0.006;
  env^.volumetricFog.absorptionDensity := 0.0015;
  env^.volumetricFog.scatteringColor := ColorCreate(150, 170, 220, 255);
  env^.volumetricFog.stepSize := 0.35; // Finer than default for small firefly halos

  // Moon (the only light with shadows)
  moon := R3D_CreateDirLight(skyParams.sunDirection, ColorCreate(170, 190, 255, 255), 2.5);
  moon.fogEnergy := 3.0;
  moonShadow := R3D_LoadShadowMap(R3D_LIGHT_DIR);
  moonShadow.softness := 0.6;

  // ========================================
  // TERRAIN
  // ========================================

  heightmap := GenImagePerlinNoise(128, 128, 0, 0, 3.0);
  terrain := R3D_GenMeshHeightmap(heightmap, Vector3Create(TERRAIN_SIZE, TERRAIN_HEIGHT, TERRAIN_SIZE));
  terrainMat := R3D_GetDefaultMaterial();
  terrainMat.albedo.color := ColorCreate(55, 70, 40, 255);
  terrainMat.orm.roughness := 0.85;

  // ========================================
  // TREES (Instanced)
  // ========================================

  trunk := R3D_GenMeshCylinder(0.15, 2.0, 6);
  leaves := R3D_GenMeshCylinderEx(1.3, 0.0, 4.0, 7, 1, True, False);

  trunkMat := R3D_GetDefaultMaterial();
  trunkMat.albedo.color := ColorCreate(70, 50, 35, 255);

  leavesMat := R3D_GetDefaultMaterial();
  leavesMat.orm.roughness := 0.9;

  // В стиле ваших предыдущих примеров используем 'or' для флагов
  treeFlags := R3D_INSTANCE_POSITION or R3D_INSTANCE_ROTATION or
               R3D_INSTANCE_SCALE or R3D_INSTANCE_COLOR;

  trunks := R3D_LoadInstanceBuffer(TREE_COUNT, treeFlags);
  leafs := R3D_LoadInstanceBuffer(TREE_COUNT, treeFlags);

  pTrunkPos := PVector3(R3D_MapInstances(trunks, R3D_INSTANCE_POSITION, False));
  pTrunkRot := PQuaternion(R3D_MapInstances(trunks, R3D_INSTANCE_ROTATION, False));
  pTrunkScale := PVector3(R3D_MapInstances(trunks, R3D_INSTANCE_SCALE, False));
  pTrunkColor := PColor(R3D_MapInstances(trunks, R3D_INSTANCE_COLOR, False));

  pLeafPos := PVector3(R3D_MapInstances(leafs, R3D_INSTANCE_POSITION, False));
  pLeafRot := PQuaternion(R3D_MapInstances(leafs, R3D_INSTANCE_ROTATION, False));
  pLeafScale := PVector3(R3D_MapInstances(leafs, R3D_INSTANCE_SCALE, False));
  pLeafColor := PColor(R3D_MapInstances(leafs, R3D_INSTANCE_COLOR, False));

  for c := 0 to (CHUNKS * CHUNKS) - 1 do
  begin
    x0 := -TERRAIN_SIZE / 2 + (c mod CHUNKS) * CHUNK_SIZE;
    z0 := -TERRAIN_SIZE / 2 + (c div CHUNKS) * CHUNK_SIZE;

    for t := 0 to TREES_PER_CHUNK - 1 do
    begin
      i := c * TREES_PER_CHUNK + t;
      tx := x0 + RandomFloat(0, CHUNK_SIZE);
      tz := z0 + RandomFloat(0, CHUNK_SIZE);
      y := TerrainHeight(heightmap, tx, tz);
      s := RandomFloat(0.7, 1.4);

      // Keep a clearing in the middle
      if (tx * tx + tz * tz) < 144.0 then
        s := 0.0;

      pTrunkPos[i] := Vector3Create(tx, y + 1.0 * s, tz);
      pLeafPos[i] := Vector3Create(tx, y + 3.5 * s, tz);

      pTrunkRot[i] := QuaternionFromEuler(0, RandomFloat(0, 2 * PI), 0);
      pLeafRot[i] := pTrunkRot[i];

      pTrunkScale[i] := Vector3Create(s, s, s);
      pLeafScale[i] := pTrunkScale[i];

      pTrunkColor[i] := WHITE;
      pLeafColor[i] := ColorFromHSV(RandomFloat(95, 140), RandomFloat(0.4, 0.7), RandomFloat(0.25, 0.45));
    end;
  end;

  R3D_UnmapInstances(trunks, treeFlags);
  R3D_UnmapInstances(leafs, treeFlags);

  // ========================================
  // FIREFLIES
  // ========================================

  glow := GenImageGradientRadial(32, 32, 0.0, WHITE, BLANK);
  glowTexture := LoadTextureFromImage(glow);
  UnloadImage(glow);

  fireflyQuad := R3D_GenMeshQuad(0.06, 0.06, 1, 1, Vector3Create(0, 0, 1));
  fireflyMat := R3D_GetDefaultMaterial();
  fireflyMat.unlit := True;
  fireflyMat.billboardMode := R3D_BILLBOARD_FRONT;
  fireflyMat.transparencyMode := R3D_TRANSPARENCY_BLEND;
  fireflyMat.blendMode := R3D_BLEND_ADDITIVE;
  fireflyMat.albedo.texture := glowTexture;
  fireflyMat.albedo.color := ColorCreate(220, 255, 120, 255);

  fireflies := R3D_LoadInstanceBuffer(FIREFLIES_, R3D_INSTANCE_POSITION);

  for i := 0 to FIREFLIES_ - 1 do
  begin
    angle := RandomFloat(0, 2 * PI);
    radius := RandomFloat(1, 22);
    x0 := radius * Cos(angle);
    z0 := radius * Sin(angle);
    fireflyHome[i] := Vector3Create(x0, TerrainHeight(heightmap, x0, z0) + RandomFloat(0.4, 2.5), z0);
  end;

  for i := 0 to FIREFLY_LIGHTS - 1 do
  begin
    fireflyLights[i] := R3D_CreateOmniLight(Vector3Zero(), 4.0, ColorCreate(200, 255, 110, 255), 0.7);
  end;

  groundHeight := TerrainHeight(heightmap, 0, 0);
  orbit.target := Vector3Create(0, groundHeight + 2.0, 0);
  orbit.distance := 9;
  orbit.yaw := 30;
  orbit.pitch := 6;
  orbit.autoSpeed := 2;

  // ========================================
  // MAIN LOOP
  // ========================================

  while not WindowShouldClose() do
  begin
    camera := OrbitCamera_Update(@orbit);
    time_val := GetTime();

    // Fireflies wander around their home
    positions := PVector3(R3D_MapInstances(fireflies, R3D_INSTANCE_POSITION, True));
    for i := 0 to FIREFLIES_ - 1 do
    begin
      t_val := time_val * 0.4 + i * 1.7;
      positions[i] := Vector3Add(fireflyHome[i], Vector3Create(
        Sin(t_val * 1.1) * 1.5,
        Sin(t_val * 1.7) * 0.4,
        Cos(t_val * 0.9) * 1.5
      ));

      if i < FIREFLY_LIGHTS then
        fireflyLights[i].position := positions[i];
    end;
    R3D_UnmapInstances(fireflies, R3D_INSTANCE_POSITION);

    BeginDrawing();
      R3D_Begin(camera);

        R3D_PushLightEx(moon, moonShadow, True);
        for i := 0 to FIREFLY_LIGHTS - 1 do
          R3D_PushLight(fireflyLights[i]);

        R3D_DrawMesh(terrain, terrainMat, Vector3Zero(), 1.0);

        // Clusters: 2x2 chunks form a group.
        // В Pascal нет step в цикле for, поэтому используем while
        gz := 0;
        while gz < CHUNKS do
        begin
          gx := 0;
          while gx < CHUNKS do
          begin
            groupMin := Vector3Create(-TERRAIN_SIZE / 2 + gx * CHUNK_SIZE, 0, -TERRAIN_SIZE / 2 + gz * CHUNK_SIZE);
            groupBox.min := groupMin;
            groupBox.max := Vector3Add(groupMin, Vector3Create(2 * CHUNK_SIZE, TERRAIN_HEIGHT + 8, 2 * CHUNK_SIZE));
            R3D_BeginCluster(groupBox);

            for c := 0 to 3 do
            begin
              cx := gx + (c mod 2);
              cz := gz + (c div 2);
              chunkMin := Vector3Create(-TERRAIN_SIZE / 2 + cx * CHUNK_SIZE, 0, -TERRAIN_SIZE / 2 + cz * CHUNK_SIZE);
              chunkBox.min := chunkMin;
              chunkBox.max := Vector3Add(chunkMin, Vector3Create(CHUNK_SIZE, TERRAIN_HEIGHT + 8, CHUNK_SIZE));
              R3D_BeginCluster(chunkBox);

                first := (cz * CHUNKS + cx) * TREES_PER_CHUNK;
                R3D_DrawMeshInstancedEx(trunk, trunkMat, trunks, first, TREES_PER_CHUNK);
                R3D_DrawMeshInstancedEx(leaves, leavesMat, leafs, first, TREES_PER_CHUNK);

              R3D_EndCluster();
            end;

            R3D_EndCluster();
            Inc(gx, 2);
          end;
          Inc(gz, 2);
        end;

        R3D_DrawMeshInstanced(fireflyQuad, fireflyMat, fireflies, FIREFLIES_);

      R3D_End();

      UI_Hint('Drag with the left mouse button to look around, scroll to zoom');
    EndDrawing();
  end;

  // ========================================
  // CLEANUP
  // ========================================

  R3D_UnloadInstanceBuffer(fireflies);
  R3D_UnloadInstanceBuffer(leafs);
  R3D_UnloadInstanceBuffer(trunks);
  UnloadTexture(glowTexture);
  UnloadImage(heightmap);
  R3D_UnloadMesh(fireflyQuad);
  R3D_UnloadMesh(leaves);
  R3D_UnloadMesh(trunk);
  R3D_UnloadMesh(terrain);
  R3D_UnloadShadowMap(moonShadow);
  R3D_UnloadAmbientMap(ambient);
  R3D_UnloadCubemap(sky);
  R3D_Close();

  CloseWindow();
end.
