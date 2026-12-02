program basics;

{$mode objfpc}{$H+}

uses
  Classes, SysUtils, CustApp, raylib, raymath, r3d, common; // common содержит OrbitCamera и UI_Hint

const
  RESOURCES_PATH = 'resources/';
  AppTitle = '[r3d] - Basics';

type
  { TBasicApp }
  TBasicApp = class(TCustomApplication)
  private
    env: PR3D_Environment;
    helmet: TR3D_Model;
    sky: TR3D_Cubemap;
    ambient: TR3D_AmbientMap;
    orbit: TOrbitCamera;
  protected
    procedure DoRun; override;
  public
    constructor Create(TheOwner: TComponent); override;
    destructor Destroy; override;
  end;

{ TBasicApp }

constructor TBasicApp.Create(TheOwner: TComponent);
begin
  inherited Create(TheOwner);

  // 1. Инициализация окна (как в C)
  InitWindow(1280, 720, AppTitle);
  SetTargetFPS(60);

  // 2. Инициализация R3D (должна быть после создания окна)
  R3D_Init();

  // 3. Настройка окружения (Environment)
  env := R3D_GetEnvironment(nil);
  R3D_SetAntiAliasingMode(nil, R3D_ANTI_ALIASING_MODE_SMAA);
  R3D_SetTextureFilter(TEXTURE_FILTER_ANISOTROPIC_8X);

  // 4. Загрузка модели
  helmet := R3D_LoadModel(RESOURCES_PATH + 'models/DamagedHelmet.glb');

  // 5. Загрузка панорамы и генерация ambient-карты (освещение и отражения)
  sky := R3D_LoadCubemap(RESOURCES_PATH + 'panorama/outdoor.hdr', R3D_CUBEMAP_LAYOUT_AUTO_DETECT);
  ambient := R3D_GenAmbientMap(sky, R3D_AMBIENT_ILLUMINATION or R3D_AMBIENT_REFLECTION);

  // Привязка к окружению
  env^.background.sky := sky;
  env^.ambient.map := ambient;

  // 6. Настройка постобработки (Tonemap и Bloom)
  env^.tonemap.mode := R3D_TONEMAP_AGX;
  env^.bloom.mode := R3D_BLOOM_MIX;
  env^.bloom.intensity := 0.03;

  // 7. Настройка орбитальной камеры
  orbit.distance := 3.2;
  orbit.yaw := 30;
  orbit.pitch := 10;
  orbit.autoSpeed := 8;
  orbit.maxDistance := 0; // 0 для значения по умолчанию
end;

procedure TBasicApp.DoRun;
var
  camera: TCamera3D;
begin
  // Главный цикл
  while not WindowShouldClose() do
  begin
    // Обновление камеры
    camera := OrbitCamera_Update(@orbit);

    BeginDrawing();
      // Отрисовка сцены R3D
      R3D_Begin(camera);
        R3D_DrawModel(helmet, Vector3Zero(), 1.0);
      R3D_End();

      // UI подсказка (из модуля common)
      UI_Hint('Drag with the left mouse button to turn around, scroll to zoom');
    EndDrawing();
  end;

  // Остановка цикла приложения
  Terminate;
end;

destructor TBasicApp.Destroy;
begin
  // Очистка ресурсов в порядке, обратном загрузке (как в C)
  R3D_UnloadAmbientMap(ambient);
  R3D_UnloadCubemap(sky);
  R3D_UnloadModel(helmet, True);

  R3D_Close();
  CloseWindow(); // Закрытие окна и OpenGL контекста

  inherited Destroy;
end;

var
  Application: TBasicApp;
begin
  Application := TBasicApp.Create(nil);
  Application.Title := AppTitle;
  Application.Run;
  Application.Free;
end.
