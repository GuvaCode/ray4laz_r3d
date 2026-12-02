program AnimationExample;

{$mode objfpc}{$H+}

uses
  SysUtils, Math, Common,
  raylib, raymath, raygui,
  r3d;

const
    RESOURCES_PATH = 'resources/';
  CROWD_ = 12;

  // Индексы анимаций YBot (порядок как в C-примере)
  ANIM_IDLE     = 0;
  ANIM_FORWARD  = 1;
  ANIM_BACKWARD = 2;
  ANIM_LEFT     = 3;
  ANIM_RIGHT    = 4;
  ANIM_COUNT    = 5;

const
  ANIMATIONS: array[0..ANIM_COUNT - 1] of PChar = (
    'idle',
    'walk forward',
    'walk backward',
    'walk left',
    'walk right'
  );

// ========================================
// HELPERS
// ========================================

{ Создаёт blend-узел, смешивающий два дочерних узла (0 -> a, 1 -> b). }
function CreateBlend(tree: PR3D_AnimationTree;
  a, b: PR3D_AnimationTreeNode): PR3D_AnimationTreeNode;
var
  params: TR3D_Blend2NodeParams;
begin
  params.blend := 0.0;
  Result := R3D_CreateBlend2Node(tree, params);
  R3D_AddAnimationNode(Result, a, 0);
  R3D_AddAnimationNode(Result, b, 1);
end;

{ Устанавливает вес blend-узла (0..1). }
procedure SetBlend(node: PR3D_AnimationTreeNode; blend: Single);
var
  params: TR3D_Blend2NodeParams;
begin
  params.blend := blend;
  R3D_SetBlend2NodeParams(node, params);
end;

// ========================================
// PROGRAM
// ========================================

var
  // Viewport / environment
  viewport: PR3D_Viewport;
  env: PR3D_Environment;

  // Sky + ambient
  sky: TR3D_Cubemap;
  ambient: TR3D_AmbientMap;

  // Light + shadow
  light: TR3D_Light;
  shadow: TR3D_ShadowMap;

  // Floor
  floor: TR3D_Mesh;
  floorMat: TR3D_Material;

  // Player (YBot)
  ybot: TR3D_Model;
  ybotAnims: TR3D_AnimationLib;
  ybotPlayer: TR3D_AnimationPlayer;
  tree: TR3D_AnimationTree;
  anims: array[0..ANIM_COUNT - 1] of PR3D_AnimationTreeNode;
  longitudinal, lateral, moveNode, root: PR3D_AnimationTreeNode;
  cycle: Single;

  // Crowd (CesiumMan)
  cesium: TR3D_Model;
  cesiumAnims: TR3D_AnimationLib;
  cesiumPlayer: TR3D_AnimationPlayer;
  crowd: TR3D_InstanceBuffer;
  crowdPositions: PVector3;
  crowdRotations: PQuaternion;

  // State
  speed: Single = 1.0;
  response: Single = 6.0;
  position: TVector3;
  motion: TVector2;

  // Camera orbit
  orbit: TOrbitCamera;

  // Loop vars
  dt, time, sideX, sideZ, angle: Single;
  input: TVector2;
  camera: TCamera3D;
  animParams: TR3D_AnimationNodeParams;
  animDuration: Single;
  i: Integer;
  instanceFlags: TR3D_InstanceFlags;
begin
  InitWindow(1280, 720, '[r3d] - Animation');
  SetTargetFPS(60);

  // --- Init R3D + viewport ---
  R3D_Init();
  viewport := R3D_LoadViewport(GetScreenWidth(), GetScreenHeight());
  R3D_SetAntiAliasingMode(viewport, R3D_ANTI_ALIASING_MODE_SMAA);

  // --- Environment ---
  env := R3D_GetEnvironment(nil);
  if env = nil then
  begin
    WriteLn('Failed to get environment');
    Halt(1);
  end;

  sky := R3D_LoadCubemap(RESOURCES_PATH + 'panorama/sky.hdr', R3D_CUBEMAP_LAYOUT_AUTO_DETECT);
  ambient := R3D_GenAmbientMap(sky, R3D_AMBIENT_ILLUMINATION or R3D_AMBIENT_REFLECTION);

  env^.background.sky := sky;
  env^.background.energy := 0.6;
  env^.ambient.map := ambient;
  env^.ambient.energy := 0.5;
  env^.tonemap.mode := R3D_TONEMAP_AGX;
  env^.ssao.enabled := True;

  // --- Light + shadow ---
  light := R3D_CreateDirLight(Vector3Create(-1, -2, -1), WHITE, 2.5);
  shadow := R3D_LoadShadowMap(R3D_LIGHT_DIR);
  shadow.softness := 2.0;

  // --- Floor ---
  floor := R3D_GenMeshPlane(100, 100, 1, 1);
  floorMat := R3D_GetDefaultMaterial();
  floorMat.albedo.color := ColorCreate(150, 150, 155, 255);
  floorMat.orm.roughness := 0.6;

  // ========================================
  // PLAYER: YBot — модель, анимации, player, дерево
  // ========================================

  ybot := R3D_LoadModel(RESOURCES_PATH + 'models/YBot.glb');
  ybotAnims := R3D_LoadAnimationLib(RESOURCES_PATH + 'models/YBot.glb');
  ybotPlayer := R3D_LoadAnimationPlayer(ybot.skeleton, ybotAnims);

  // Корневая кость 0: убираем смещение бёдер — персонаж "идёт на месте"
  tree := R3D_LoadAnimationTreeEx(ybotPlayer, 12, 0);

  // Все walk-циклы должны длиться одинаково, иначе ноги рассинхронизируются.
  // Каждая анимация ускоряется/замедляется под длительность forward.
  cycle := R3D_GetAnimation(ybotAnims, ANIMATIONS[ANIM_FORWARD])^.duration;

  for i := 0 to ANIM_COUNT - 1 do
  begin
    animDuration := R3D_GetAnimation(ybotAnims, ANIMATIONS[i])^.duration;

   // animParams := Default(TR3D_AnimationNodeParams);

    if i = ANIM_IDLE then
      animParams.state.speed := 1.0
    else
      animParams.state.speed := animDuration / cycle;
    animParams.state.play := True;
    animParams.state.loop := True;
    StrCopy(animParams.name, ANIMATIONS[i]);

    anims[i] := R3D_CreateAnimationNode(@tree, animParams);
  end;

  longitudinal := CreateBlend(@tree, anims[ANIM_FORWARD], anims[ANIM_BACKWARD]);
  lateral      := CreateBlend(@tree, anims[ANIM_LEFT],    anims[ANIM_RIGHT]);
  moveNode     := CreateBlend(@tree, longitudinal,        lateral);
  root         := CreateBlend(@tree, anims[ANIM_IDLE],    moveNode);
  R3D_AddRootAnimationNode(@tree, root);

  // ========================================
  // CROWD: CesiumMan — общая модель + общий player, инстансы
  // ========================================

  cesium := R3D_LoadModel(RESOURCES_PATH + 'models/CesiumMan.glb');
  cesiumAnims := R3D_LoadAnimationLib(RESOURCES_PATH + 'models/CesiumMan.glb');
  cesiumPlayer := R3D_LoadAnimationPlayer(cesium.skeleton, cesiumAnims);
  R3D_SetAnimationLoop(@cesiumPlayer, 0, True);
  R3D_PlayAnimation(@cesiumPlayer, 0);

  instanceFlags := (R3D_INSTANCE_POSITION or R3D_INSTANCE_ROTATION);
  crowd := R3D_LoadInstanceBuffer(CROWD_, instanceFlags);

  // ========================================
  // SETTINGS
  // ========================================

  position := Vector3Zero();
  motion := Vector2Create(0, 0);

  orbit.distance := 4.5;
  orbit.yaw := 200;
  orbit.pitch := 15;
  orbit.autoSpeed := 0;
  orbit.target := Vector3Create(0, 1.0, 0);

  // ========================================
  // MAIN LOOP
  // ========================================

  while not WindowShouldClose() do
  begin
    dt := GetFrameTime();
    time := GetTime();

    // --- Player: WASD -> направление, сглаженное ---
    input := Vector2Create(
      Single(Ord(IsKeyDown(KEY_A)) - Ord(IsKeyDown(KEY_D))),
      Single(Ord(IsKeyDown(KEY_W)) - Ord(IsKeyDown(KEY_S)))
    );
    input := Vector2Normalize(input);
    motion := Vector2Lerp(motion, input, Clamp(response * dt, 0.0, 1.0));

    position.x := position.x + motion.x * 1.2 * speed * dt;
    position.z := position.z + motion.y * 1.2 * speed * dt;
    orbit.target := Vector3Add(position, Vector3Create(0, 1.0, 0));

    // Веса дерева:
    //  root         — насколько персонаж двигается вообще
    //  moveNode     — доля бокового шага (0.5 для диагонали)
    //  longitudinal — направление по оси Z
    //  lateral      — направление по оси X
    sideX := Abs(motion.x);
    sideZ := Abs(motion.y);

    SetBlend(root, Clamp(Vector2Length(motion), 0.0, 1.0));

    if (sideX + sideZ) > 1e-4 then
      SetBlend(moveNode, sideX / (sideX + sideZ))
    else
      SetBlend(moveNode, 0.0);

    if motion.y < 0.0 then
      SetBlend(longitudinal, 1.0)
    else
      SetBlend(longitudinal, 0.0);

    if motion.x < 0.0 then
      SetBlend(lateral, 1.0)
    else
      SetBlend(lateral, 0.0);

    // Обновляем дерево: продвигает анимации, смешивает, отправляет позу на GPU
    R3D_UpdateAnimationTree(@tree, speed * dt);

    // --- Crowd: ходят по кругу ---
    R3D_UpdateAnimationPlayer(@cesiumPlayer, dt);

    crowdPositions := R3D_MapInstances(crowd, R3D_INSTANCE_POSITION, True);
    crowdRotations := R3D_MapInstances(crowd, R3D_INSTANCE_ROTATION, True);
    for i := 0 to CROWD_ - 1 do
    begin
      angle := 2.0 * PI * i / CROWD_ + 0.12 * time;
      crowdPositions[i] := Vector3Create(6.0 * Cos(angle), 0, 6.0 * Sin(angle));
      // Лицом в направлении движения по кругу
      crowdRotations[i] := QuaternionFromEuler(0, -angle, 0);
    end;
    R3D_UnmapInstances(crowd, instanceFlags);

    camera := OrbitCamera_Update(@orbit);

    BeginDrawing();

      R3D_Begin(camera);
        R3D_PushLightEx(light, shadow, True);
        R3D_DrawMesh(floor, floorMat, Vector3Zero(), 1.0);
        R3D_DrawAnimatedModel(ybot, tree.player, position, 1.0);
        R3D_DrawAnimatedModelInstanced(cesium, cesiumPlayer, crowd, CROWD_);
      R3D_End();

      UI_Begin('ANIMATION');
          UI_Text(TextFormat('Direction: %.2f left, %.2f forward', motion.x, motion.y));
          UI_Slider('Speed', @speed, 0.0, 2.0);
          UI_Slider('Response', @response, 1.0, 20.0);
      UI_End();

      DrawText('WASD to walk, drag with the left mouse button to turn around',
        10, GetScreenHeight() - 30, 20, LIGHTGRAY);

      DrawFPS(10, GetScreenHeight() - 60);
    EndDrawing();
  end;

  // ========================================
  // CLEANUP (порядок как в C-примере)
  // ========================================

  R3D_UnloadInstanceBuffer(crowd);
  R3D_UnloadAnimationPlayer(cesiumPlayer);
  R3D_UnloadAnimationLib(cesiumAnims);
  R3D_UnloadModel(cesium, True);

  R3D_UnloadAnimationTree(tree);
  R3D_UnloadAnimationPlayer(ybotPlayer);
  R3D_UnloadAnimationLib(ybotAnims);
  R3D_UnloadModel(ybot, True);

  R3D_UnloadShadowMap(shadow);
  R3D_UnloadAmbientMap(ambient);
  R3D_UnloadCubemap(sky);
  R3D_UnloadMesh(floor);

  R3D_UnloadViewport(viewport);
  R3D_Close();

  CloseWindow();
end.
