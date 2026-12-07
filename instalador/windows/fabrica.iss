; Instalador do Windows (Inno Setup 6). Gerado pelo workflow
; .github/workflows/pacote-desktop.yml:
;   ISCC /DVersao=1.2.3 /DOrigem=<pasta Release do Flutter> /DSaida=<dist> fabrica.iss
; A pasta de origem já tem servidor\ (back-end) e site\ (versão web).
;
; Ao desinstalar, roda o app com --desinstalar ANTES de apagar os arquivos:
; ele remove o que o assistente criou (AWS, contêineres, banco, imagens) e
; pergunta se a pessoa quer desinstalar também o Docker e o AWS CLI.

#define Nome "Fábrica de Software"
#define Exe "fabrica_software_app.exe"
#ifndef Versao
  #define Versao "0.0.0"
#endif
#ifndef Origem
  #define Origem "..\..\build\windows\x64\runner\Release"
#endif
#ifndef Saida
  #define Saida "..\..\dist"
#endif

[Setup]
AppId={{6F1A2C4B-5D3E-4B7A-9C1F-FA8B1C2D3E4F}
AppName={#Nome}
AppVersion={#Versao}
AppPublisher=Fábrica de Software
AppPublisherURL=https://github.com/elronyjunior/FabricaDeSoftware-Frontend
DefaultDirName={autopf}\FabricaDeSoftware
DefaultGroupName={#Nome}
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
OutputDir={#Saida}
OutputBaseFilename=FabricaDeSoftware-Windows-Setup-{#Versao}
SetupIconFile=..\..\windows\runner\resources\app_icon.ico
UninstallDisplayName={#Nome}
UninstallDisplayIcon={app}\{#Exe}
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
CloseApplications=yes

[Languages]
Name: "ptbr"; MessagesFile: "compiler:Languages\BrazilianPortuguese.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "{#Origem}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\{#Nome}"; Filename: "{app}\{#Exe}"
Name: "{group}\Configurar servidor"; Filename: "{app}\{#Exe}"; Parameters: "--configurar"
Name: "{group}\Desinstalar {#Nome}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#Nome}"; Filename: "{app}\{#Exe}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#Exe}"; Description: "Abrir e instalar o servidor agora"; Flags: nowait postinstall skipifsilent

[UninstallRun]
Filename: "{app}\{#Exe}"; Parameters: "--desinstalar"; Flags: waituntilterminated; RunOnceId: "ApagarServidor"
