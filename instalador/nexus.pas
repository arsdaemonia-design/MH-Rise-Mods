{ Mods de Nexus: el usuario los descarga y aqui se buscan, descomprimen y colocan. }
const
  NUM = 8;
  HERIDAS = 0;  { mod propio: se reconoce por el nombre, no por el numero de Nexus }
  URL = 'https://www.nexusmods.com/monsterhunterrise/mods/';

var
  NId, NKey, NName, NFile: array[0..NUM - 1] of String;
  NSel: array[0..NUM - 1] of Boolean;
  NPage: TWizardPage;
  NList: TNewCheckListBox;
  NNote: TNewStaticText;
  NExtra, NResult: String;
  NLog: TStringList;
  NBest: array[0..NUM - 1] of Int64;
  NFin, NInicio, NVisto: DWORD;
  EPage: TOutputProgressWizardPage;
  DPage: TDownloadWizardPage;

function PackDir: String;
begin
  Result := ExpandConstant('{app}\PackMods_Desinstalar');
end;

procedure NSet(I: Integer; Id, Key, Name: String);
begin
  NId[I] := Id; NKey[I] := Key; NName[I] := Name;
end;

function EsArchivo(F: String): Boolean;
var E: String;
begin
  E := Lowercase(ExtractFileExt(F));
  Result := (E = '.zip') or (E = '.rar') or (E = '.7z');
end;

function GetTickCount: DWORD; external 'GetTickCount@kernel32.dll stdcall';
function GetDriveType(Raiz: String): UINT; external 'GetDriveTypeW@kernel32.dll stdcall';

function EsMod(I: Integer; L: String): Boolean;
begin
  if I = HERIDAS then Result := (Pos('heridas', L) > 0) and (Pos('progresivas', L) > 0)
  else Result := (Pos('-' + NId[I] + '-', L) > 0) and (Pos(NKey[I], L) > 0);
end;

{ Carpetas donde no hay descargas y que harian lenta la busqueda. }
function Omitir(L: String): Boolean;
begin
  Result := (L = '.') or (L = '..') or (L = 'windows') or (L = 'appdata') or (L = 'programdata') or
    (L = 'node_modules') or (L = '.git') or (L = 'natives') or (L = 'reframework') or (L = 'reshade-shaders') or
    (L = '_packtmp') or (L = 'packmods_desinstalar') or (L = 'windowsapps') or (Copy(L, 1, 1) = '$');
end;

{ Nexus nombra las descargas "Nombre-ID-version-fecha". Busca tambien en subcarpetas y se queda con la mas reciente. }
procedure BuscarEn(Dir: String; Nivel: Integer);
var R: TFindRec; I: Integer; L: String; T: Int64;
begin
  if (Dir = '') or ((NFin <> 0) and (GetTickCount > NFin)) then Exit;
  if not FindFirst(AddBackslash(Dir) + '*', R) then Exit;
  try
    repeat
      L := Lowercase(R.Name);
      if R.Attributes and FILE_ATTRIBUTE_DIRECTORY <> 0 then begin
        if (Nivel > 0) and (R.Attributes and FILE_ATTRIBUTE_SYSTEM = 0) and not Omitir(L) then begin
          if (NFin <> 0) and (GetTickCount - NVisto > 150) then begin
            NVisto := GetTickCount;
            EPage.SetText('Buscando en todo el PC. Puede tardar hasta un minuto.', AddBackslash(Dir) + R.Name);
            EPage.SetProgress(NVisto - NInicio, 60000);
          end;
          BuscarEn(AddBackslash(Dir) + R.Name, Nivel - 1);
        end;
      end else if EsArchivo(R.Name) then
        for I := 0 to NUM - 1 do
          if EsMod(I, L) then begin
            T := Int64(R.LastWriteTime.dwHighDateTime) * 4294967296 + Int64(R.LastWriteTime.dwLowDateTime);
            if (NFile[I] = '') or (T > NBest[I]) then begin NBest[I] := T; NFile[I] := AddBackslash(Dir) + R.Name; end;
          end;
    until not FindNext(R);
  finally
    FindClose(R);
  end;
end;

function Descargas: String;
begin
  if RegQueryStringValue(HKCU, 'Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders',
    '{374DE290-123F-4565-9164-39C4925E467B}', Result) then
    StringChangeEx(Result, '%USERPROFILE%', GetEnv('USERPROFILE'), True)
  else
    Result := GetEnv('USERPROFILE') + '\Downloads';
end;

function Faltan: Integer;
var I: Integer;
begin
  Result := 0;
  for I := 0 to NUM - 1 do if NFile[I] = '' then Result := Result + 1;
end;

{ Las heridas no cuentan: si no estan en el PC, se descargan solas. }
function FaltanMano: Integer;
begin
  Result := Faltan;
  if NFile[HERIDAS] = '' then Result := Result - 1;
end;

{ Los sitios habituales: Descargas, Escritorio, Documentos, junto al instalador y la carpeta del juego. }
procedure BuscarRapido;
begin
  BuscarEn(Descargas, 3);
  BuscarEn(ExpandConstant('{src}'), 3);
  BuscarEn(WizardDirValue, 3);
  BuscarEn(ExpandConstant('{userdesktop}'), 3);
  BuscarEn(ExpandConstant('{userdocs}'), 3);
  BuscarEn(NExtra, 5);
end;

procedure BuscarRaiz(Dir: String; Nivel: Integer);
var Q: DWORD;
begin
  if (Faltan = 0) or (GetTickCount - NInicio > 60000) then Exit;
  { Como mucho 20 s por disco: los de la nube son lentisimos. }
  Q := GetTickCount;
  NFin := Q + 20000;
  if NFin > NInicio + 60000 then NFin := NInicio + 60000;
  BuscarEn(Dir, Nivel);
  Log('Busqueda en ' + Dir + ': ' + IntToStr(GetTickCount - Q) + ' ms, faltan ' + IntToStr(Faltan));
  NFin := 0;
end;

procedure BuscarEnTodo;
var I: Integer; D: String; T: UINT;
begin
  NInicio := GetTickCount; NVisto := 0;
  EPage.Caption := 'Buscando los mods';
  EPage.Description := 'Por si los guardaste en otra carpeta.';
  EPage.SetText('Buscando en todo el PC. Puede tardar hasta un minuto.', '');
  EPage.SetProgress(0, 60000);
  EPage.Show;
  try
    BuscarRaiz(GetEnv('USERPROFILE'), 7);
    for I := Ord('C') to Ord('Z') do begin
      D := Chr(I) + ':\';
      T := GetDriveType(D);
      if (T = 2) or (T = 3) then BuscarRaiz(D, 7);
    end;
  finally
    EPage.Hide;
    EPage.Caption := 'Descomprimiendo los mods';
    EPage.Description := 'El de heridas es grande y puede tardar un minuto.';
  end;
end;

procedure Buscar(Todo: Boolean);
var I: Integer; P: String;
begin
  for I := 0 to NUM - 1 do if not FileExists(NFile[I]) then NFile[I] := '';
  P := ExpandConstant('{param:NEXUS|}');
  if WizardSilent and (P <> 'rapido') and (P <> 'pc') then begin
    if P <> 'descargar' then BuscarEn(P, 3);
  end
  else begin
    if P <> 'pc' then BuscarRapido;
    if (Todo or (P = 'pc')) and (Faltan > 0) then BuscarEnTodo;
  end;
  NList.Items.Clear;
  for I := 0 to NUM - 1 do
    if NFile[I] <> '' then
      NList.AddCheckBox(NName[I], 'Encontrado', 0, True, True, False, True, nil)
    else if I = HERIDAS then
      NList.AddCheckBox(NName[I], 'Se descarga sola (1.4 GB)', 0, not WizardSilent or (P = 'descargar'), True, False, True, nil)
    else
      NList.AddCheckBox(NName[I], 'Falta', 0, False, False, False, True, nil);
  if FaltanMano = 0 then
    NNote.Caption := 'Está todo listo. Pulsa Siguiente.'
  else
    NNote.Caption := 'Faltan ' + IntToStr(FaltanMano) + '. Marca los que quieras. Pulsa "Abrir las páginas que faltan" y, en cada una, entra en Files y elige ' +
      '"Manual download" > "Slow download" (cuenta gratis de Nexus). No los descomprimas. ' +
      'Si ya los tienes, da igual en qué carpeta: pulsa "Buscar en todo el PC".';
end;

procedure ClicPaginas(Sender: TObject);
var I, E: Integer;
begin
  for I := 0 to NUM - 1 do
    if (NFile[I] = '') and (I <> HERIDAS) then ShellExec('open', URL + NId[I] + '?tab=files', '', '', SW_SHOWNORMAL, ewNoWait, E);
end;

procedure ClicBuscar(Sender: TObject);
begin
  Buscar(True);
end;

procedure ClicCarpeta(Sender: TObject);
begin
  if BrowseForFolder('Elige la carpeta donde guardaste las descargas', NExtra, False) then Buscar(False);
end;

procedure Boton(Texto: String; X, Y, W: Integer; Clic: TNotifyEvent);
var B: TNewButton;
begin
  B := TNewButton.Create(NPage);
  B.Parent := NPage.Surface; B.Caption := Texto;
  B.Left := ScaleX(X); B.Top := Y; B.Width := ScaleX(W); B.Height := WizardForm.NextButton.Height;
  B.OnClick := Clic;
end;

procedure InitializeWizard;
var H: Integer;
begin
  NSet(HERIDAS, 'heridas', '', 'Heridas Progresivas (ocupa 3 GB)');
  NSet(1, '299', '4k hud', 'HUD en 4K');
  NSet(2, '892', 'feminine', 'Animaciones femeninas');
  NSet(3, '155', 'weakness', 'Iconos de debilidades y estados');
  NSet(4, '31', 'lut', 'Sin filtro de color (Disabled LUT)');
  NSet(5, '37', 'risetweaks', 'RiseTweaks (FPS)');
  NSet(6, '97', 'consumables', 'Consumibles infinitos');
  NSet(7, '1168', 'cinematic', 'Cinematic Ascent (más efectos para ReShade)');

  NPage := CreateCustomPage(wpSelectDir, 'Otros mods (opcional)',
    'Descarga los zip y este instalador los coloca por ti.');
  H := WizardForm.NextButton.Height;
  NList := TNewCheckListBox.Create(NPage);
  NList.Parent := NPage.Surface;
  NList.Width := NPage.SurfaceWidth; NList.Height := NPage.SurfaceHeight - H - ScaleY(66);
  NList.Anchors := [akLeft, akTop, akRight, akBottom];
  NNote := TNewStaticText.Create(NPage);
  NNote.Parent := NPage.Surface; NNote.AutoSize := False; NNote.WordWrap := True;
  NNote.Top := NList.Height + ScaleY(6); NNote.Width := NPage.SurfaceWidth; NNote.Height := ScaleY(54);
  Boton('Abrir las páginas que faltan', 0, NPage.SurfaceHeight - H, 165, @ClicPaginas);
  Boton('Buscar en todo el PC', 171, NPage.SurfaceHeight - H, 130, @ClicBuscar);
  Boton('Otra carpeta...', 307, NPage.SurfaceHeight - H, 95, @ClicCarpeta);
  DPage := CreateDownloadPage('Descargando las heridas', 'Son 1.4 GB. Puedes detenerlo y ponerlas otro día.', nil);
  EPage := CreateOutputProgressPage('Descomprimiendo los mods', 'El de heridas es grande y puede tardar un minuto.');
  Buscar(False);
end;

procedure BuscarCarpetas(Base, Nombre: String; Nivel: Integer; L: TStringList);
var R: TFindRec;
begin
  if (Nivel < 0) or not FindFirst(Base + '\*', R) then Exit;
  try
    repeat
      if (R.Attributes and FILE_ATTRIBUTE_DIRECTORY <> 0) and (R.Name <> '.') and (R.Name <> '..') then
        if CompareText(R.Name, Nombre) = 0 then L.Add(Base + '\' + R.Name)
        else BuscarCarpetas(Base + '\' + R.Name, Nombre, Nivel - 1, L);
    until not FindNext(R);
  finally
    FindClose(R);
  end;
end;

{ Coloca un archivo. Si habia otro que no puso el pack, lo guarda para devolverlo al desinstalar. }
procedure Colocar(Src, Rel: String);
var Dst, Old: String;
begin
  Dst := ExpandConstant('{app}\') + Rel;
  if FileExists(Dst) then
    if NLog.IndexOf(Rel) < 0 then begin
      Old := PackDir + '\previos\' + Rel;
      ForceDirectories(ExtractFileDir(Old));
      if not FileExists(Old) then
        if not RenameFile(Dst, Old) then RaiseException('No se pudo guardar una copia de ' + Rel);
    end;
  if FileExists(Dst) then
    if not DeleteFile(Dst) then RaiseException('No se pudo reemplazar ' + Rel);
  ForceDirectories(ExtractFileDir(Dst));
  if not RenameFile(Src, Dst) then RaiseException('No se pudo copiar ' + Rel);
  if NLog.IndexOf(Rel) < 0 then NLog.Add(Rel);
end;

procedure ColocarCarpeta(Src, Rel: String);
var R: TFindRec;
begin
  if not FindFirst(Src + '\*', R) then Exit;
  try
    repeat
      if R.Attributes and FILE_ATTRIBUTE_DIRECTORY = 0 then Colocar(Src + '\' + R.Name, Rel + '\' + R.Name)
      else if (R.Name <> '.') and (R.Name <> '..') then ColocarCarpeta(Src + '\' + R.Name, Rel + '\' + R.Name);
    until not FindNext(R);
  finally
    FindClose(R);
  end;
end;

procedure ColocarSueltos(Dir, Mascara, Rel: String);
var R: TFindRec;
begin
  if not FindFirst(Dir + '\' + Mascara, R) then Exit;
  try
    repeat
      if R.Attributes and FILE_ATTRIBUTE_DIRECTORY = 0 then Colocar(Dir + '\' + R.Name, Rel + R.Name);
    until not FindNext(R);
  finally
    FindClose(R);
  end;
end;

{ REFramework solo lee la carpeta natives si esta opcion esta activa. }
procedure ActivarNatives;
var F: String; L: TArrayOfString; I: Integer; Hecho: Boolean;
begin
  F := ExpandConstant('{app}\re2_fw_config.txt');
  if FileExists(F) then LoadStringsFromFile(F, L);
  Hecho := False;
  for I := 0 to GetArrayLength(L) - 1 do
    if Pos('LooseFileLoader_Enabled=', L[I]) = 1 then begin
      if L[I] = 'LooseFileLoader_Enabled=true' then Exit;
      L[I] := 'LooseFileLoader_Enabled=true'; Hecho := True;
    end;
  if not Hecho then begin
    I := GetArrayLength(L); SetArrayLength(L, I + 1); L[I] := 'LooseFileLoader_Enabled=true';
  end;
  if not SaveStringsToFile(F, L, False) then RaiseException('No se pudo activar la carga de texturas.');
  if NLog.IndexOf('*natives') < 0 then NLog.Add('*natives');
end;

{ Solo si no hay uno: no se pisa la configuracion de quien ya usa ReShade. }
procedure PonerIni(Ajuste: String);
var F: String;
begin
  F := ExpandConstant('{app}\ReShade.ini');
  if FileExists(F) then Exit;
  ExtractTemporaryFile('ReShade.ini');
  if not FileCopy(ExpandConstant('{tmp}\ReShade.ini'), F, True) then Exit;
  if Ajuste <> '' then SetIniString('GENERAL', 'PresetPath', Ajuste, F);
  NLog.Add('ReShade.ini');
end;

procedure ColocarMod(I: Integer; Tmp: String);
var N, R, S: TStringList; D: String; Antes: Integer;
begin
  N := TStringList.Create; R := TStringList.Create; S := TStringList.Create;
  Antes := NLog.Count;
  try
    BuscarCarpetas(Tmp, 'natives', 3, N);
    BuscarCarpetas(Tmp, 'reframework', 3, R);
    BuscarCarpetas(Tmp, 'reshade-shaders', 3, S);
    if (N.Count > 1) or (R.Count > 1) or (S.Count > 1) then
      RaiseException('trae varias versiones dentro; instálalo a mano');
    if N.Count + R.Count + S.Count = 0 then begin
      ColocarSueltos(Tmp, '*.lua', 'reframework\autorun\');
      if (NLog.Count = Antes) and not FileExists(ExpandConstant('{app}\reframework\autorun\Infinite_Consumables.lua')) then
        RaiseException('no reconozco lo que trae dentro');
    end;
    if N.Count = 1 then begin ColocarCarpeta(N[0], 'natives'); ActivarNatives; end;
    if R.Count = 1 then ColocarCarpeta(R[0], 'reframework');
    if S.Count = 1 then begin
      ColocarCarpeta(S[0], 'reshade-shaders');
      ColocarSueltos(ExtractFileDir(S[0]), '*.ini', '');
      { El autor incluye ReShade para quien no lo tenga. }
      if not FileExists(ExpandConstant('{app}\dxgi.dll')) then begin
        S.Clear; BuscarCarpetas(Tmp, 'IF YOU DON''T HAVE RESHADE INCLUDE THIS', 1, S);
        if S.Count = 1 then D := S[0] else D := '';
        if (D <> '') and FileExists(D + '\dxgi.dll') then Colocar(D + '\dxgi.dll', 'dxgi.dll');
      end;
      PonerIni('.\Cinematic Ascent.ini');
    end;
  finally
    N.Free; R.Free; S.Free;
  end;
end;

function TmpDir: String;
begin
  Result := ExpandConstant('{app}\_packtmp');
end;

function AlDescomprimir(const ArchiveName, FileName: String; const Progress, ProgressMax: Int64): Boolean;
begin
  if ProgressMax > 0 then EPage.SetProgress(Progress * 1000 / ProgressMax, 1000);
  Result := True;
end;

{ Si falla o se cancela, el resto del pack se instala igual. }
procedure DescargarHeridas;
var M: String; Libre, Total: Int64;
begin
  M := '';
  if GetSpaceOnDisk64(ExpandConstant('{tmp}'), Libre, Total) and (Libre < 1600000000) then
    M := 'no hay espacio en el disco de Windows para descargarlas'
  else begin
    DPage.Clear;
    DPage.Add('{#HUrl}', 'Heridas Progresivas.zip', '{#HSha}');
    DPage.Show;
    try
      try
        DPage.Download;
        NFile[HERIDAS] := ExpandConstant('{tmp}\Heridas Progresivas.zip');
      except
        if DPage.AbortedByUser then M := 'cancelaste la descarga'
        else M := 'no se pudieron descargar';
        Log('Error al descargar las heridas: ' + GetExceptionMessage);
      end;
    finally
      DPage.Hide;
    end;
  end;
  if M <> '' then begin
    NSel[HERIDAS] := False;
    NResult := NResult + #13#10 + '- ' + NName[HERIDAS] + ': ' + M + '. Abre otra vez el instalador, o bájalas de github.com/{#Repo}/releases';
  end;
end;

{ Devuelve un mensaje si no se puede seguir. }
function DescomprimirNexus: String;
var I, N: Integer; Libre, Total, Hace: Int64;
begin
  Result := ''; N := 0;
  for I := 0 to NUM - 1 do begin
    NSel[I] := ((NFile[I] <> '') or (I = HERIDAS)) and NList.Checked[I];
    if NSel[I] then N := N + 1;
  end;
  if N = 0 then Exit;
  Hace := 0;
  if NSel[HERIDAS] then Hace := Hace + 3000000000;
  { La descarga ocupa sitio en el disco de Windows; si es el del juego, se suma. }
  if NSel[HERIDAS] and (NFile[HERIDAS] = '') and (CompareText(ExtractFileDrive(ExpandConstant('{tmp}')), ExtractFileDrive(ExpandConstant('{app}'))) = 0) then
    Hace := Hace + 1500000000;
  if (Hace > 0) and GetSpaceOnDisk64(ExpandConstant('{app}'), Libre, Total) then
    if Libre < Hace then begin
      Result := 'Faltan unos ' + IntToStr(Hace / 1000000000 + 1) + ' GB libres en el disco del juego. Libera espacio o desmarca los mods grandes.'; Exit;
    end;
  if NSel[HERIDAS] and (NFile[HERIDAS] = '') then DescargarHeridas;
  for I := 0 to NUM - 1 do if NSel[I] then Log('Encontrado: ' + NFile[I]);
  Log('Mods de Nexus elegidos: ' + IntToStr(N));
  DelTree(TmpDir, True, True, True);
  for I := 0 to NUM - 1 do
    if NSel[I] then begin
      Log('Descomprimiendo ' + NFile[I]);
      EPage.SetText(NName[I], '');
      EPage.SetProgress(0, 100);
      EPage.Show;
      try
        try
          ForceDirectories(TmpDir + '\' + NId[I]);
          ExtractArchive(NFile[I], TmpDir + '\' + NId[I], '', True, @AlDescomprimir);
        except
          NSel[I] := False;
          NFile[I] := '';
          NResult := NResult + #13#10 + '- ' + NName[I] + ': la descarga está dañada o incompleta. Vuelve a descargarla.';
          Log('Error al descomprimir ' + NFile[I] + ': ' + GetExceptionMessage);
        end;
      finally
        EPage.Hide;
      end;
    end;
end;

#include "reshade.pas"

procedure ColocarNexus;
var I, K: Integer; F: String; L: TArrayOfString;
begin
  NLog := TStringList.Create;
  NLog.CaseSensitive := False;
  F := PackDir + '\nexus.txt';
  if FileExists(F) then begin
    LoadStringsFromFile(F, L);
    for I := 0 to GetArrayLength(L) - 1 do NLog.Add(L[I]);
  end;
  ColocarReShade;
  { Las heridas van al final: si otro mod cambia el mismo monstruo, se quedan ellas. }
  for K := 1 to NUM do begin
    I := K mod NUM;
    if NSel[I] then begin
      WizardForm.StatusLabel.Caption := 'Colocando: ' + NName[I];
      try
        ColocarMod(I, TmpDir + '\' + NId[I]);
      except
        NResult := NResult + #13#10 + '- ' + NName[I] + ': ' + GetExceptionMessage;
        Log('Error al colocar ' + NName[I] + ': ' + GetExceptionMessage);
      end;
    end;
  end;
  DelTree(TmpDir, True, True, True);
  if NLog.Count > 0 then begin
    SetArrayLength(L, NLog.Count);
    for I := 0 to NLog.Count - 1 do L[I] := NLog[I];
    ForceDirectories(PackDir);
    SaveStringsToUTF8File(F, L, False);
  end;
  NLog.Free;
end;

procedure QuitarNexus;
var L, C: TArrayOfString; I, J: Integer; A, D, F, Old: String;
begin
  F := PackDir + '\nexus.txt';
  if not LoadStringsFromFile(F, L) then Exit;
  A := ExpandConstant('{app}');
  for I := 0 to GetArrayLength(L) - 1 do
    if L[I] = '*natives' then begin
      if LoadStringsFromFile(A + '\re2_fw_config.txt', C) then begin
        for J := 0 to GetArrayLength(C) - 1 do
          if Pos('LooseFileLoader_Enabled=', C[J]) = 1 then C[J] := 'LooseFileLoader_Enabled=false';
        SaveStringsToFile(A + '\re2_fw_config.txt', C, False);
      end;
    end else if (L[I] <> '') and (Pos('..', L[I]) = 0) and (Pos(':', L[I]) = 0) then begin
      DeleteFile(A + '\' + L[I]);
      if CompareText(ExtractFileName(L[I]), 'heridas_rathian.lua') = 0 then DelTree(A + '\reframework\data\heridas_rathian*.json', False, True, False);
      if L[I] = 'dxgi.dll' then DeleteFile(A + '\ReShade.log');
      Old := PackDir + '\previos\' + L[I];
      if FileExists(Old) then RenameFile(Old, A + '\' + L[I]);
      D := ExtractFileDir(A + '\' + L[I]);
      while (Length(D) > Length(A)) and RemoveDir(D) do D := ExtractFileDir(D);
    end;
  DeleteFile(F);
  DelTree(PackDir + '\previos', True, True, True);
end;
