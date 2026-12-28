; Instalador del pack. Se compila con Inno Setup 6.
#define Nombre "Pack de Mods MH Rise"
#define Ver "1.8"
#include "github.iss"
#ifndef HUrl
#define HUrl "https://github.com/" + Repo + "/releases/download/" + Tag + "/" + HZip
#endif

[Setup]
AppId={{7C1E6B52-3F0A-4C6E-9D57-2A8B41E0C9D3}
AppName={#Nombre}
AppVersion={#Ver}
DefaultDirName={code:GameDir}
AppendDefaultDirName=no
DirExistsWarning=no
UsePreviousAppDir=yes
DisableProgramGroupPage=yes
DisableWelcomePage=yes
DisableReadyPage=yes
DisableDirPage=no
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=commandline
UninstallFilesDir={app}\PackMods_Desinstalar
OutputBaseFilename=Instalar Pack de Mods
OutputDir=salida
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
CloseApplications=no
ArchiveExtraction=full

[Languages]
Name: "es"; MessagesFile: "compiler:Languages\Spanish.isl"

[Messages]
es.SelectDirLabel3=Los mods se instalarán en la carpeta del juego. Si la carpeta de abajo es la correcta, solo pulsa Siguiente.
es.SelectDirBrowseLabel=Si no lo es, pulsa Examinar y elige la carpeta donde está MonsterHunterRise.exe.

[Tasks]
Name: "reshade"; Description: "Instalar ReShade con el ajuste Niebla + Luz Indirecta (se descarga de su web oficial; pide más tarjeta gráfica)"
Name: "reemplazar"; Description: "Reemplazar el REFramework que ya tienes por el del pack (se guarda una copia)"; Flags: unchecked; Check: TieneRef

[Files]
Source: "archivos\dinput8.dll"; DestDir: "{app}"; Flags: onlyifdoesntexist; Tasks: not reemplazar
Source: "archivos\dinput8.dll"; DestDir: "{app}"; Flags: ignoreversion; Tasks: reemplazar; BeforeInstall: GuardarCopia
Source: "archivos\reframework\plugins\*"; DestDir: "{app}\reframework\plugins"; Flags: onlyifdoesntexist
Source: "archivos\reframework\autorun\reframework-d2d.lua"; DestDir: "{app}\reframework\autorun"; Flags: onlyifdoesntexist
Source: "archivos\reframework\autorun\*"; Excludes: "reframework-d2d.lua"; DestDir: "{app}\reframework\autorun"; Flags: ignoreversion
Source: "archivos\reframework\images\*"; DestDir: "{app}\reframework\images"; Flags: ignoreversion recursesubdirs
Source: "ReShade.ini"; Flags: dontcopy
Source: "ajustes\*.ini"; DestDir: "{app}"; Flags: onlyifdoesntexist; Tasks: reshade
Source: "ajustes\niebla_real.json"; DestDir: "{app}\reframework\data"; Flags: onlyifdoesntexist
Source: "licencias\*"; DestDir: "{app}\PackMods_Desinstalar\licencias"; Flags: ignoreversion

[UninstallDelete]
Type: files; Name: "{app}\reframework\data\niebla_real.json"
Type: files; Name: "{app}\reframework\data\niebla_real_diagnostico.json"
Type: files; Name: "{app}\reframework\data\damage_tuner.json"
Type: files; Name: "{app}\reframework\data\monster_status_hud.json"
Type: files; Name: "{app}\reframework\data\gathering_radar.json"

[Code]
#include "nexus.pas"

const EXE = 'MonsterHunterRise.exe';

{ Busca el juego en todas las bibliotecas de Steam. }
function GameDir(Param: String): String;
var Steam, L, P: String; Lines: TArrayOfString; I, J: Integer;
begin
  Result := '';
  if not RegQueryStringValue(HKCU, 'Software\Valve\Steam', 'SteamPath', Steam) then
    if not RegQueryStringValue(HKLM32, 'SOFTWARE\Valve\Steam', 'InstallPath', Steam) then
      Steam := ExpandConstant('{commonpf32}\Steam');
  StringChangeEx(Steam, '/', '\', True);
  Result := Steam + '\steamapps\common\MonsterHunterRise';
  if FileExists(Result + '\' + EXE) then Exit;
  if LoadStringsFromFile(Steam + '\steamapps\libraryfolders.vdf', Lines) then
    for I := 0 to GetArrayLength(Lines) - 1 do begin
      L := Trim(Lines[I]);
      if Pos('"path"', L) = 1 then begin
        Delete(L, 1, 6);
        J := Pos('"', L);
        P := Copy(L, J + 1, Length(L) - J - 1);
        StringChangeEx(P, '\\', '\', True);
        P := P + '\steamapps\common\MonsterHunterRise';
        if FileExists(P + '\' + EXE) then begin Result := P; Exit; end;
      end;
    end;
end;

function TieneRef: Boolean;
begin
  Result := FileExists(ExpandConstant('{app}\dinput8.dll')) and
    not FileExists(ExpandConstant('{app}\PackMods_Desinstalar\unins000.exe'));
end;

procedure GuardarCopia;
var F: String;
begin
  F := ExpandConstant('{app}\dinput8.dll');
  if FileExists(F) and not FileExists(F + '.antes_del_pack') then
    if not RenameFile(F, F + '.antes_del_pack') then
      RaiseException('No se pudo guardar una copia de dinput8.dll. Cierra el juego y vuelve a intentarlo.');
end;

function JuegoAbierto: Boolean;
var W: Variant;
begin
  Result := False;
#ifdef PRUEBA
  Exit; { solo para probar en carpetas falsas }
#endif
  try
    W := CreateOleObject('WbemScripting.SWbemLocator');
    W := W.ConnectServer('.', 'root\cimv2');
    Result := W.ExecQuery('SELECT ProcessId FROM Win32_Process WHERE Name="' + EXE + '"').Count > 0;
  except
  end;
end;

{ Se ejecuta tambien en instalaciones silenciosas. }
function PrepareToInstall(var NeedsRestart: Boolean): String;
var T: String;
begin
  Result := '';
  T := ExpandConstant('{app}\packmods_prueba.tmp');
  if not FileExists(ExpandConstant('{app}\') + EXE) then
    Result := 'En esa carpeta no está MonsterHunterRise.exe. Vuelve atrás y elige la carpeta del juego.' + #13#10#13#10 +
      'En Steam: clic derecho en el juego > Administrar > Ver archivos locales.'
  else if JuegoAbierto then
    Result := 'Monster Hunter Rise está abierto. Ciérralo y vuelve a intentarlo.'
  else if not SaveStringToFile(T, 'x', False) then
    Result := 'No hay permiso para escribir en esa carpeta. Cierra este instalador y ábrelo con clic derecho > Ejecutar como administrador.'
  else begin
    DeleteFile(T);
    NResult := '';
    Result := DescomprimirNexus;
    if Result = '' then DescargarReShade;
  end;
end;

function NextButtonClick(CurPageID: Integer): Boolean;
begin
  Result := True;
  if (CurPageID = wpSelectDir) and not FileExists(AddBackslash(WizardDirValue) + EXE) then begin
    SuppressibleMsgBox('En esa carpeta no está MonsterHunterRise.exe. Elige la carpeta del juego.' + #13#10#13#10 +
      'En Steam: clic derecho en el juego > Administrar > Ver archivos locales.', mbError, MB_OK, IDOK);
    Result := False;
  end;
  if (CurPageID = NPage.ID) and (FaltanMano > 0) then
    Result := SuppressibleMsgBox('Faltan ' + IntToStr(FaltanMano) + ' mods de la lista. ¿Seguir sin ellos?' + #13#10#13#10 +
      'Los puedes añadir otro día abriendo este instalador otra vez.', mbConfirmation, MB_YESNO, IDYES) = IDYES;
end;

procedure CurStepChanged(Step: TSetupStep);
begin
  if Step = ssPostInstall then ColocarNexus;
end;

procedure CurPageChanged(CurPageID: Integer);
begin
  { Al entrar se busca de nuevo, porque la carpeta del juego pudo cambiar. No se pierde lo ya encontrado. }
  if (CurPageID = NPage.ID) and (Faltan > 0) then Buscar(False);
  if CurPageID = wpFinished then
    WizardForm.FinishedLabel.Caption := '¡Listo! Abre el juego y pulsa Insert > Script Generated UI para ver los mods.' + #13#10#13#10 +
      'Para quitarlos: Configuración de Windows > Aplicaciones > {#Nombre}.';
  if (CurPageID = wpFinished) and (NResult <> '') then
    WizardForm.FinishedLabel.Caption := WizardForm.FinishedLabel.Caption + #13#10#13#10 + 'Estos no se pudieron instalar:' + NResult;
end;

function InitializeUninstall: Boolean;
begin
  Result := not JuegoAbierto;
  if not Result then SuppressibleMsgBox('Cierra Monster Hunter Rise antes de desinstalar.', mbError, MB_OK, IDOK);
end;

{ Devuelve el REFramework que habia antes del pack. }
procedure CurUninstallStepChanged(Step: TUninstallStep);
var F: String;
begin
  if Step = usUninstall then QuitarNexus;
  if Step = usPostUninstall then begin
    F := ExpandConstant('{app}\dinput8.dll');
    if FileExists(F + '.antes_del_pack') and not FileExists(F) then RenameFile(F + '.antes_del_pack', F);
  end;
end;
