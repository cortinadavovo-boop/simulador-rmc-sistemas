; ============================================================
;  NFC-e RMC - Script do Inno Setup 6 (https://jrsoftware.org)
;  Como usar: abra este arquivo no "Inno Setup Compiler" e clique
;  em Build > Compile (F9). O instalador sai na pasta "dist".
;  (ou execute compilar_instalador.bat)
; ============================================================
#define MyAppName "NFC-e RMC"
#define MyAppVersion "1.0.0"
#define MyPublisher "MERCADO MIRANDA"
#if FileExists(SourcePath + "redist\node-x64.msi")
  #define HaveNode
#endif

[Setup]
AppId={{3F2B7A18-6C4D-4E9A-8B15-7D0C9E2A41F6}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyPublisher}
DefaultDirName={localappdata}\NFC-e RMC
DefaultGroupName=MERCADO MIRANDA\NFC-e RMC
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
OutputDir=dist
OutputBaseFilename=NFC-e-RMC-Setup-{#MyAppVersion}
SetupIconFile=app\icone.ico
UninstallDisplayIcon={app}\icone.ico
WizardStyle=modern
WizardImageFile=assets\wizard.bmp
WizardSmallImageFile=assets\small.bmp
Compression=lzma2
SolidCompression=yes

[Languages]
Name: "brazilianportuguese"; MessagesFile: "compiler:Languages\BrazilianPortuguese.isl"

[Tasks]
Name: "desktopicon"; Description: "Criar atalhos na área de trabalho"; GroupDescription: "Atalhos:"
Name: "firewall"; Description: "Liberar as portas 3000 e 3443 no Firewall (outros PCs e o leitor de código de barras do celular acessarem o sistema)"; GroupDescription: "Rede:"; Flags: unchecked

[Files]
; O banco de dados (pasta data) é criado na primeira execução e nunca é sobrescrito.
Source: "app\*"; DestDir: "{app}"; Excludes: "data\*"; Flags: recursesubdirs createallsubdirs ignoreversion
#ifdef HaveNode
Source: "redist\node-x64.msi"; DestDir: "{tmp}"; Flags: deleteafterinstall
#endif

[Icons]
Name: "{autodesktop}\NFC-e RMC"; Filename: "{app}\nfce.bat"; WorkingDir: "{app}"; IconFilename: "{app}\icone.ico"; Flags: runminimized; Tasks: desktopicon
Name: "{autodesktop}\Cupom Fiscal"; Filename: "{app}\cupom.bat"; WorkingDir: "{app}"; IconFilename: "{app}\icone.ico"; Flags: runminimized; Tasks: desktopicon
Name: "{autodesktop}\Cadastro de Produtos"; Filename: "{app}\cadprodutos.bat"; WorkingDir: "{app}"; IconFilename: "{app}\icone.ico"; Flags: runminimized; Tasks: desktopicon
Name: "{autodesktop}\Orçamentos RMC"; Filename: "{app}\orcamentos.bat"; WorkingDir: "{app}"; IconFilename: "{app}\icone.ico"; Flags: runminimized; Tasks: desktopicon
Name: "{autodesktop}\Ordens de Serviço"; Filename: "{app}\os.bat"; WorkingDir: "{app}"; IconFilename: "{app}\icone.ico"; Flags: runminimized; Tasks: desktopicon
Name: "{autodesktop}\Contas à Receber"; Filename: "{app}\contas.bat"; WorkingDir: "{app}"; IconFilename: "{app}\icone.ico"; Flags: runminimized; Tasks: desktopicon
Name: "{autodesktop}\Agente TEF 4.1.8"; Filename: "{app}\agente.bat"; WorkingDir: "{app}"; IconFilename: "{app}\icone.ico"; Flags: runminimized; Tasks: desktopicon
Name: "{group}\NFC-e RMC"; Filename: "{app}\nfce.bat"; WorkingDir: "{app}"; IconFilename: "{app}\icone.ico"; Flags: runminimized
Name: "{group}\Cupom Fiscal"; Filename: "{app}\cupom.bat"; WorkingDir: "{app}"; IconFilename: "{app}\icone.ico"; Flags: runminimized
Name: "{group}\Cadastro de Produtos"; Filename: "{app}\cadprodutos.bat"; WorkingDir: "{app}"; IconFilename: "{app}\icone.ico"; Flags: runminimized
Name: "{group}\Orçamentos RMC"; Filename: "{app}\orcamentos.bat"; WorkingDir: "{app}"; IconFilename: "{app}\icone.ico"; Flags: runminimized
Name: "{group}\Ordens de Serviço"; Filename: "{app}\os.bat"; WorkingDir: "{app}"; IconFilename: "{app}\icone.ico"; Flags: runminimized
Name: "{group}\Contas à Receber"; Filename: "{app}\contas.bat"; WorkingDir: "{app}"; IconFilename: "{app}\icone.ico"; Flags: runminimized
Name: "{group}\Agente TEF 4.1.8"; Filename: "{app}\agente.bat"; WorkingDir: "{app}"; IconFilename: "{app}\icone.ico"; Flags: runminimized
Name: "{group}\Desinstalar NFC-e RMC"; Filename: "{uninstallexe}"

[Registry]
Root: HKCU; Subkey: "Software\MERCADO MIRANDA\NFC-e RMC"; ValueType: dword; ValueName: "Firewall"; ValueData: 1; Tasks: firewall; Flags: uninsdeletekey

[Run]
; --- Pré-requisito: Node.js (só executa se faltar) ---
#ifdef HaveNode
Filename: "msiexec.exe"; Parameters: "/i ""{tmp}\node-x64.msi"" /passive"; StatusMsg: "Instalando o Node.js..."; Check: NeedNode; Flags: waituntilterminated
#else
Filename: "{cmd}"; Parameters: "/C winget install -e --id OpenJS.NodeJS.LTS --accept-package-agreements --accept-source-agreements"; StatusMsg: "Instalando o Node.js (winget)..."; Check: NeedNode; Flags: waituntilterminated runhidden
#endif
; --- Firewall (pede permissão de administrador) ---
Filename: "powershell.exe"; Parameters: "-NoProfile -Command ""Start-Process netsh -ArgumentList 'advfirewall firewall add rule name=NFC-e-RMC-3000 dir=in action=allow protocol=TCP localport=3000,3443' -Verb RunAs -Wait"""; StatusMsg: "Liberando as portas 3000 e 3443 no Firewall..."; Tasks: firewall; Flags: waituntilterminated runhidden
; --- Abrir ao final ---
Filename: "{app}\nfce.bat"; Description: "Abrir o NFC-e RMC agora"; Flags: postinstall shellexec nowait skipifsilent runminimized

[UninstallRun]
Filename: "powershell.exe"; Parameters: "-NoProfile -Command ""Get-CimInstance Win32_Process -Filter 'Name=''node.exe''' | Where-Object CommandLine -match 'ExperimentalWarning server.js|node agente.js' | Invoke-CimMethod -MethodName Terminate"""; RunOnceId: "StopNode"; Flags: runhidden waituntilterminated
Filename: "powershell.exe"; Parameters: "-NoProfile -Command ""Start-Process netsh -ArgumentList 'advfirewall firewall delete rule name=NFC-e-RMC-3000' -Verb RunAs -Wait"""; RunOnceId: "RemoveFirewall"; Check: FirewallWasAdded; Flags: runhidden waituntilterminated

[UninstallDelete]
Type: dirifempty; Name: "{app}"

[Code]
function RunCmd(const Params: String): Integer;
var
  rc: Integer;
begin
  if not Exec(ExpandConstant('{cmd}'), Params, '', SW_HIDE, ewWaitUntilTerminated, rc) then
    rc := -1;
  Result := rc;
end;

{ Node.js 22 ou superior e obrigatorio (usa o SQLite embutido do Node) }
function NeedNode: Boolean;
begin
  Result := RunCmd('/C node -e "process.exit(+process.versions.node.split(''.'')[0]>=22?0:1)"') <> 0;
end;

function FirewallWasAdded: Boolean;
begin
  Result := RegValueExists(HKCU, 'Software\MERCADO MIRANDA\NFC-e RMC', 'Firewall');
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssPostInstall then
    if NeedNode then
      MsgBox('O Node.js 22 ou superior não foi encontrado. Instale-o em https://nodejs.org (versão LTS) e abra o NFC-e RMC novamente.', mbInformation, MB_OK);
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if CurUninstallStep = usPostUninstall then
    if DirExists(ExpandConstant('{app}\data')) then
      if MsgBox('Deseja apagar também o banco de dados (vendas, clientes, produtos) e os logs?' + #13#10 + 'Escolha Não para mantê-los.', mbConfirmation, MB_YESNO or MB_DEFBUTTON2) = IDYES then
        DelTree(ExpandConstant('{app}\data'), True, True, True);
end;
