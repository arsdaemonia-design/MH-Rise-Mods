{ ReShade y los efectos del ajuste. Se descargan de sus paginas oficiales, en versiones fijas y con su huella SHA-256. }
const
  RNUM = 13;
  RS_URL = 'https://reshade.me/downloads/ReShade_Setup_6.8.0.exe';
  RS_SHA = '207aea16205fbf952bc8fe1879966672454cf04002e7ad34237c7990a5b3c0b4';

var
  RUrl, RRel, RSha: array[0..RNUM - 1] of String;
  RListo: Boolean;

procedure RSet(I: Integer; Url, Rel, Sha: String);
begin
  RUrl[I] := Url; RRel[I] := Rel; RSha[I] := Sha;
end;

procedure RLista;
begin
  RSet(0, 'https://raw.githubusercontent.com/crosire/reshade-shaders/fd0022170615ce0d8162d219bff07232fa6dd84f/Shaders/ReShade.fxh',
    'reshade-shaders\shaders\ReShade.fxh', '6dabfbbaf968c3871905d2ea17f96572ff7b1cec01310b5d0e5252b66b30174f');
  RSet(1, 'https://raw.githubusercontent.com/crosire/reshade-shaders/fd0022170615ce0d8162d219bff07232fa6dd84f/Shaders/ReShadeUI.fxh',
    'reshade-shaders\shaders\ReShadeUI.fxh', '78adf672df47460297eb9fe6dd238d2aafa24510b52b84feb1a745dff70eb901');
  RSet(2, 'https://raw.githubusercontent.com/crosire/reshade-shaders/fd0022170615ce0d8162d219bff07232fa6dd84f/Shaders/DrawText.fxh',
    'reshade-shaders\shaders\DrawText.fxh', 'b79cc4dfb3e98bcf4c06193d00ea7631d74f467f73a4deeeee13e71336d3e680');
  RSet(3, 'https://raw.githubusercontent.com/crosire/reshade-shaders/fd0022170615ce0d8162d219bff07232fa6dd84f/Textures/FontAtlas.png',
    'reshade-shaders\textures\FontAtlas.png', '11a711a8167d1c1606892e6fa6f661a477e749d6cbdb1ff700ac381842066ec3');
  RSet(4, 'https://raw.githubusercontent.com/CeeJayDK/SweetFX/93ddf39b357f5da534ed6d34ba4ec8cc7dcfa361/Shaders/SweetFX/CAS.fx',
    'reshade-shaders\shaders\CAS.fx', '5cbf1468b75d0d221067bdc7bca658f531816c3b24e0eef8654d9d2a7d1a1c46');
  RSet(5, 'https://raw.githubusercontent.com/martymcmodding/qUINT/98fed77b26669202027f575a6d8f590426c21ebd/Shaders/qUINT_mxao.fx',
    'reshade-shaders\shaders\qUINT\qUINT_mxao.fx', 'fdd84443706a92753ac255d9912ceb5f8e03a4bba88ddfb06a85b5654a9590e1');
  RSet(6, 'https://raw.githubusercontent.com/martymcmodding/qUINT/98fed77b26669202027f575a6d8f590426c21ebd/Shaders/qUINT_common.fxh',
    'reshade-shaders\shaders\qUINT\qUINT_common.fxh', '30cf03a1869e33e9b92f09f79ac9217c001472d014ab91ef3e87e0d41e3f55ec');
  RSet(7, 'https://raw.githubusercontent.com/umar-afzaal/LumeniteFX/76fa3e4d601c97e9bc63f119c01405b7b9938885/Shaders/lumenite_Kernel.fx',
    'reshade-shaders\shaders\lumenite_Kernel.fx', '463d2bada33fd3058383bc0273aba74df9d5f1db75fe13d8f305a22bf94526e3');
  RSet(8, 'https://raw.githubusercontent.com/umar-afzaal/LumeniteFX/76fa3e4d601c97e9bc63f119c01405b7b9938885/Shaders/lumenite_SSSR.fx',
    'reshade-shaders\shaders\lumenite_SSSR.fx', 'a9ad257a2ce7a7bcfb080dbfd7f320448d9d58c755545fe5eadba0653ad04dfb');
  RSet(9, 'https://raw.githubusercontent.com/umar-afzaal/LumeniteFX/76fa3e4d601c97e9bc63f119c01405b7b9938885/Shaders/include/lumenite_Projections.fxh',
    'reshade-shaders\shaders\Include\lumenite_Projections.fxh', '709ec414649b74e573ca0f12a5ef25998d332238f7cab14a3d91053c8d388cab');
  RSet(10, 'https://raw.githubusercontent.com/umar-afzaal/LumeniteFX/76fa3e4d601c97e9bc63f119c01405b7b9938885/Shaders/include/lumenite_Helpers.fxh',
    'reshade-shaders\shaders\Include\lumenite_Helpers.fxh', '8826d613944be27e14095982b20098fff6d45e91c7d4028473c2f5b784c80028');
  RSet(11, 'https://raw.githubusercontent.com/umar-afzaal/LumeniteFX/76fa3e4d601c97e9bc63f119c01405b7b9938885/Shaders/include/lumenite_Compute.fxh',
    'reshade-shaders\shaders\Include\lumenite_Compute.fxh', '736e3f39fc0c48a405c4d10b0d158502009db940e2673ff778e6b919d3c1a55f');
  RSet(12, 'https://raw.githubusercontent.com/umar-afzaal/LumeniteFX/76fa3e4d601c97e9bc63f119c01405b7b9938885/Shaders/include/lumenite_ColorManagement.fxh',
    'reshade-shaders\shaders\Include\lumenite_ColorManagement.fxh', '116d3c41cd48f7787a2ed87eefc65fb2d9083fc1ab609766a3fbcca3e62649a6');
end;

{ El instalador oficial lleva un zip dentro. La posicion vale para la version fijada en RS_SHA. }
procedure SacarZip(Exe, Zip: String);
var A, B: TFileStream;
begin
  A := TFileStream.Create(Exe, fmOpenRead or fmShareDenyWrite);
  try
    B := TFileStream.Create(Zip, fmCreate);
    try
      A.Seek(152576, soFromBeginning);
      B.CopyFrom(A, 4067098 - 152576, 65536);
    finally
      B.Free;
    end;
  finally
    A.Free;
  end;
end;

procedure DescargarReShade;
var I: Integer; D, F: String;
begin
  RListo := False;
  if not WizardIsTaskSelected('reshade') then Exit;
  RLista;
  D := TmpDir + '\reshade\';
  EPage.SetText('Descargando ReShade y sus efectos', '');
  EPage.SetProgress(0, RNUM + 1);
  EPage.Show;
  try
    try
      if not FileExists(ExpandConstant('{app}\dxgi.dll')) then begin
        DownloadTemporaryFile(RS_URL, 'reshade_setup.exe', RS_SHA, nil);
        SacarZip(ExpandConstant('{tmp}\reshade_setup.exe'), ExpandConstant('{tmp}\reshade_setup.zip'));
        ForceDirectories(D + 'setup');
        ExtractArchive(ExpandConstant('{tmp}\reshade_setup.zip'), D + 'setup', '', True, nil);
        if not FileExists(D + 'setup\ReShade64.dll') then RaiseException('falta ReShade64.dll');
      end;
      for I := 0 to RNUM - 1 do begin
        EPage.SetProgress(I + 1, RNUM + 1);
        F := 'rs_' + IntToStr(I);
        DownloadTemporaryFile(RUrl[I], F, RSha[I], nil);
        ForceDirectories(ExtractFileDir(D + RRel[I]));
        if not FileCopy(ExpandConstant('{tmp}\') + F, D + RRel[I], False) then RaiseException('no se pudo guardar ' + RRel[I]);
      end;
      RListo := True;
    except
      NResult := NResult + #13#10 + '- ReShade: no se pudo descargar. Revisa tu internet y abre otra vez el instalador.';
      Log('Error al descargar ReShade: ' + GetExceptionMessage);
    end;
  finally
    EPage.Hide;
  end;
end;

procedure ColocarReShade;
var I: Integer; D: String;
begin
  if not RListo then Exit;
  D := TmpDir + '\reshade\';
  try
    for I := 0 to RNUM - 1 do Colocar(D + RRel[I], RRel[I]);
    if not FileExists(ExpandConstant('{app}\dxgi.dll')) then Colocar(D + 'setup\ReShade64.dll', 'dxgi.dll');
    PonerIni('');
  except
    NResult := NResult + #13#10 + '- ReShade: ' + GetExceptionMessage;
    Log('Error al colocar ReShade: ' + GetExceptionMessage);
  end;
end;
