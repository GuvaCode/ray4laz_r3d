program character;

{$mode objfpc}{$H+}

uses
  SysUtils, Math, raylib, raymath, r3d, common;

const
  RESOURCES_PATH = 'resources/';
  BOX_COUNT      = 6;
  MAX_SPLATS     = 64;

  GRAVITY        = -20.0;
  MOVE_SPEED     = 5.0;
  JUMP_SPEED     = 8.0;

type
  TBox = record
    bounds: TBoundingBox;
    color: TColor;
  end;

var
  // Environment & Lighting
  env: PR3D_Environment;
  sky: TR3D_Cubemap;
  ambient: TR3D_AmbientMap;
  sun: TR3D_Light;
  sunShadow: TR3D_ShadowMap;

  // Level geometry
  grid: TR3D_AlbedoMap;
  ground: TR3D_Mesh;
  groundMat: TR3D_Material;
  groundBox: TBoundingBox;
  boxes: array[0..BOX_COUNT - 1] of TBox;
  cube: TR3D_Mesh;
  boxMat: TR3D_Material;
  slopeData: TR3D_MeshData;
  slope: TR3D_Mesh;
  slopeTransform: TMatrix;

  // Character controller
  capsule: TR3D_Capsule;
  capsuleMesh: TR3D_Mesh;
  velocity: TVector3;
  solidMat, ghostMat: TR3D_Material;

  // Decals
  splat: TR3D_Decal;
  splatTransforms: array[0..MAX_SPLATS - 1] of TMatrix;
  splatCount: Integer = 0;

  // Camera
  orbit: TOrbitCamera;

  // Loop variables
  dt, yaw_: Single;
  forward, right_, input, down, motion, center, size, middle: TVector3;
  grounded: Boolean;
  i, index: Integer;
  camera: TCamera3D;
  ray: TRay;
  hit, other: TRayCollision;
  spin, align_: TQuaternion;
  rotation: TMatrix;
  b: TBoundingBox;

begin
  InitWindow(1280, 720, '[r3d] - Character');
  SetTargetFPS(60);

  R3D_Init();
  env := R3D_GetEnvironment(nil);
  R3D_SetAntiAliasingMode(nil, R3D_ANTI_ALIASING_MODE_SMAA);
  R3D_SetTextureFilter(TEXTURE_FILTER_ANISOTROPIC_8X);
  R3D_SetTextureWrap(TEXTURE_WRAP_REPEAT);

  // --- Environment ---
  sky := R3D_GenProceduralSky(512, R3D_PROCEDURAL_SKY_BASE);
  ambient := R3D_GenAmbientMap(sky, R3D_AMBIENT_ILLUMINATION or R3D_AMBIENT_REFLECTION);
  env^.background.sky := sky;
  env^.ambient.map := ambient;
  env^.tonemap.mode := R3D_TONEMAP_ACES;
  env^.ssao.enabled := True;

  // --- Lighting ---
  sun := R3D_CreateDirLight(Vector3Create(-1, -1.5, -0.7), WHITE, 2.5);
  sunShadow := R3D_LoadShadowMap(R3D_LIGHT_DIR);

  // ========================================
  // LEVEL: ground, boxes, slope
  // ========================================

  grid := R3D_LoadAlbedoMap(RESOURCES_PATH + 'images/placeholder.png', WHITE);

  ground := R3D_GenMeshPlane(100, 100, 1, 1);
  groundMat := R3D_GetDefaultMaterial();
  groundMat.albedo := grid;
  groundMat.uvScale := Vector2Create(50, 50);
  groundBox.min := Vector3Create(-50, -1, -50);
  groundBox.max := Vector3Create(50, 0, 50);

  // Back wall
  boxes[0].bounds.min := Vector3Create(-6.0, 0.0, -7.0);
  boxes[0].bounds.max := Vector3Create(6.0, 3.0, -6.4);
  boxes[0].color := ColorCreate(230, 120, 90, 255);
  // Low platform
  boxes[1].bounds.min := Vector3Create(4.0, 0.0, 0.0);
  boxes[1].bounds.max := Vector3Create(7.0, 1.0, 3.0);
  boxes[1].color := ColorCreate(110, 170, 230, 255);
  // High platform
  boxes[2].bounds.min := Vector3Create(7.0, 0.0, 3.5);
  boxes[2].bounds.max := Vector3Create(9.0, 2.0, 5.5);
  boxes[2].color := ColorCreate(110, 170, 230, 255);
  // Pillar
  boxes[3].bounds.min := Vector3Create(-4.5, 0.0, -0.5);
  boxes[3].bounds.max := Vector3Create(-3.5, 4.0, 0.5);
  boxes[3].color := ColorCreate(240, 200, 90, 255);
  // Side wall
  boxes[4].bounds.min := Vector3Create(-7.0, 0.0, 2.0);
  boxes[4].bounds.max := Vector3Create(-6.4, 1.6, 8.0);
  boxes[4].color := ColorCreate(230, 120, 90, 255);
  // Wall to hide behind
  boxes[5].bounds.min := Vector3Create(-1.0, 0.0, -4.0);
  boxes[5].bounds.max := Vector3Create(1.0, 2.5, -3.4);
  boxes[5].color := ColorCreate(150, 210, 120, 255);

  cube := R3D_GenMeshCube(1, 1, 1);
  boxMat := R3D_GetDefaultMaterial();

  slopeData := R3D_GenMeshDataSlope(3, 2, 4, Vector3Create(0, 1, 1));
  slope := R3D_LoadMesh(R3D_PRIMITIVE_TRIANGLES, slopeData, nil);
  slopeTransform := MatrixTranslate(5.5, 1.0, 7.0);

  // ========================================
  // CHARACTER: Capsule controller
  // ========================================

  // Примечание: поле 'end' в C-структуре переименовано в 'end_',
  // так как 'end' является зарезервированным словом в Pascal.
  capsule.start := Vector3Create(0, 0.4, 3);
  capsule.end_ := Vector3Create(0, 1.4, 3);
  capsule.radius := 0.4;

  capsuleMesh := R3D_GenMeshCapsule(0.4, 1.0, 32, 32);
  velocity := Vector3Zero();

  // Solid pass (Stencil: marks visible pixels)
  solidMat := R3D_GetDefaultMaterial();
  solidMat.albedo.color := ColorCreate(70, 140, 255, 255);
  solidMat.orm.roughness := 0.3;
  solidMat.stencil.mode := R3D_COMPARE_ALWAYS;
  solidMat.stencil.ref := 1;
  solidMat.stencil.opPass := R3D_STENCIL_REPLACE;

  // Ghost pass (Stencil: drawn through walls where mark is missing)
  ghostMat := R3D_GetDefaultMaterial();
  ghostMat.albedo.color := ColorCreate(120, 190, 255, 90);
  ghostMat.unlit := True;
  ghostMat.transparencyMode := R3D_TRANSPARENCY_BLEND;
  ghostMat.depth.mode := R3D_COMPARE_ALWAYS;
  ghostMat.stencil.mode := R3D_COMPARE_NOTEQUAL;
  ghostMat.stencil.ref := 1;

  // ========================================
  // PAINT SPLATS (Decals)
  // ========================================

  splat := R3D_DECAL_BASE;
  splat.albedo := R3D_LoadAlbedoMap(RESOURCES_PATH + 'images/decal.png', WHITE);
  splat.normal := R3D_LoadNormalMap(RESOURCES_PATH + 'images/decal_normal.png', 1.0);
  splat.normalThreshold := 60.0;
  splat.fadeWidth := 15.0;

  // ========================================
  // SETTINGS
  // ========================================

  orbit.distance := 8.0;
  orbit.yaw := 0.0;
  orbit.pitch := 25.0;
  orbit.autoSpeed := 0.0;

  // ========================================
  // MAIN LOOP
  // ========================================

  while not WindowShouldClose() do
  begin
    dt := GetFrameTime();

    // --- Movement input, relative to the camera ---
    yaw_ := orbit.yaw * DEG2RAD;
    forward := Vector3Create(-Sin(yaw_), 0, -Cos(yaw_));
    right_ := Vector3Create(Cos(yaw_), 0, -Sin(yaw_));

    // В Pascal Ord(Boolean) дает 0 или 1, что эмулирует вычитание булевых значений из C
    input := Vector3Add(
      Vector3Scale(forward, Single(Ord(IsKeyDown(KEY_W)) - Ord(IsKeyDown(KEY_S)))),
      Vector3Scale(right_, Single(Ord(IsKeyDown(KEY_D)) - Ord(IsKeyDown(KEY_A))))
    );
    input := Vector3Normalize(input);

    // --- Grounded check ---
    down := Vector3Create(0, -1, 0);
    grounded := R3D_CheckCapsuleSupportBoundingBox(capsule, down, 0.05, groundBox, nil)
             or R3D_CheckCapsuleSupportMesh(capsule, down, 0.2, slopeData, slopeTransform, nil);

    for i := 0 to BOX_COUNT - 1 do
      grounded := grounded or R3D_CheckCapsuleSupportBoundingBox(capsule, down, 0.05, boxes[i].bounds, nil);

    if grounded and (velocity.y <= 0.0) then
    begin
      if IsKeyPressed(KEY_SPACE) then
        velocity.y := JUMP_SPEED
      else
        velocity.y := 0.0;
    end
    else
      velocity.y := velocity.y + GRAVITY * dt;

    // --- Move & Slide ---
    motion := Vector3Scale(input, MOVE_SPEED * dt);
    motion.y := velocity.y * dt;

    motion := R3D_SlideCapsuleBoundingBox(capsule, motion, groundBox, nil);
    motion := R3D_SlideCapsuleMesh(capsule, motion, slopeData, slopeTransform, nil);

    for i := 0 to BOX_COUNT - 1 do
      motion := R3D_SlideCapsuleBoundingBox(capsule, motion, boxes[i].bounds, nil);

    capsule.start := Vector3Add(capsule.start, motion);
    capsule.end_ := Vector3Add(capsule.end_, motion);

    center := Vector3Lerp(capsule.start, capsule.end_, 0.5);
    orbit.target := Vector3Add(center, Vector3Create(0, 0.8, 0));
    camera := OrbitCamera_Update(@orbit);

    // --- Paint: raycast to place decals ---
    if IsMouseButtonPressed(MOUSE_BUTTON_RIGHT) then
    begin
      ray := GetScreenToWorldRay(GetMousePosition(), camera);

      hit := R3D_RaycastBoundingBox(ray, groundBox);
      other := R3D_RaycastMesh(ray, slopeData, slopeTransform);
      if other.hit and ((not hit.hit) or (other.distance < hit.distance)) then
        hit := other;

      for i := 0 to BOX_COUNT - 1 do
      begin
        other := R3D_RaycastBoundingBox(ray, boxes[i].bounds);
        if other.hit and ((not hit.hit) or (other.distance < hit.distance)) then
          hit := other;
      end;

      if hit.hit then
      begin
        spin := QuaternionFromAxisAngle(Vector3Create(0, 1, 0), Single(GetRandomValue(0, 360)) * DEG2RAD);
        align_ := QuaternionFromVector3ToVector3(Vector3Create(0, 1, 0), hit.normal);
        rotation := QuaternionToMatrix(QuaternionMultiply(align_, spin));

        index := splatCount mod MAX_SPLATS;
        Inc(splatCount);
        splatTransforms[index] := MatrixMultiply(
          MatrixMultiply(MatrixScale(1.2, 0.5, 1.2), rotation),
          MatrixTranslate(hit.point.x, hit.point.y, hit.point.z)
        );
      end;
    end;

    BeginDrawing();
      R3D_Begin(camera);
        R3D_PushLightEx(sun, sunShadow, True);

        R3D_DrawMesh(ground, groundMat, Vector3Zero(), 1.0);

        boxMat.albedo.color := ColorCreate(190, 190, 200, 255);
        R3D_DrawMeshPro(slope, boxMat, slopeTransform);

        for i := 0 to BOX_COUNT - 1 do
        begin
          b := boxes[i].bounds;
          boxMat.albedo.color := boxes[i].color;
          size := Vector3Subtract(b.max, b.min);
          middle := Vector3Lerp(b.min, b.max, 0.5);
          R3D_DrawMeshEx(cube, boxMat, middle, QuaternionIdentity(), size);
        end;

        for i := 0 to MAX_SPLATS - 1 do
        begin
          if i >= splatCount then Break;
          R3D_DrawDecalPro(splat, splatTransforms[i]);
        end;

        // Отрисовка персонажа (сначала solid, затем ghost для эффекта рентгена)
        R3D_DrawMesh(capsuleMesh, solidMat, center, 1.0);
        R3D_DrawMesh(capsuleMesh, ghostMat, center, 1.0);
      R3D_End();

      UI_Hint('WASD to move, space to jump, right click to paint, drag to turn the camera');
    EndDrawing();
  end;

  // ========================================
  // CLEANUP
  // ========================================

  R3D_UnloadDecalMaps(splat);
  R3D_UnloadMeshData(slopeData);
  R3D_UnloadMesh(slope);
  R3D_UnloadMesh(capsuleMesh);
  R3D_UnloadMesh(cube);
  R3D_UnloadMesh(ground);
  R3D_UnloadAlbedoMap(grid);
  R3D_UnloadShadowMap(sunShadow);
  R3D_UnloadAmbientMap(ambient);
  R3D_UnloadCubemap(sky);
  R3D_Close();

  CloseWindow();
end.
