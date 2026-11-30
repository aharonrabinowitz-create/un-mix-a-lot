; Un-Mix-a-Lot Windows installer (NSIS). Build with installer/build.sh.
; Per-user install (no administrator needed). The program files are small; Python and the libraries are
; downloaded during setup by "Install Un-Mix-a-Lot.bat".
Unicode True
!include "MUI2.nsh"
!include "LogicLib.nsh"
!include "FileFunc.nsh"
!insertmacro GetOptions

Var IsUpdate   ; 1 when the app started setup with /UPDATE (the in-app "Update now" button)

!define APP "Un-Mix-a-Lot"
!ifndef VERSION
  !define VERSION "1.0"   ; build.sh passes the real version from stemsplit/__init__.py
!endif
!define UNKEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\${APP}"

Name "${APP}"
OutFile "${OUTFILE}"
InstallDir "$LOCALAPPDATA\${APP}"
InstallDirRegKey HKCU "Software\${APP}" "InstallDir"
RequestExecutionLevel user
SetCompressor /SOLID lzma
BrandingText "${APP} ${VERSION}"

VIProductVersion "${VERSION}.0"
VIAddVersionKey "ProductName" "${APP}"
VIAddVersionKey "FileDescription" "${APP} setup"
VIAddVersionKey "FileVersion" "${VERSION}"
VIAddVersionKey "LegalCopyright" "Free to use"

!define MUI_ICON "stage\icon.ico"
!define MUI_UNICON "stage\icon.ico"
!define MUI_ABORTWARNING
!define MUI_WELCOMEPAGE_TITLE "Welcome to ${APP}"
!define MUI_WELCOMEPAGE_TEXT "This installs ${APP}, a free app that splits audio and video into voices, music and sound effects.$\r$\n$\r$\nSetup downloads Python and the audio libraries, so it needs an internet connection. It takes 5 to 15 minutes and can download up to about 3 GB (much less if your computer has no NVIDIA graphics card).$\r$\n$\r$\nNo administrator rights are needed."
!define MUI_FINISHPAGE_RUN
!define MUI_FINISHPAGE_RUN_TEXT "Start ${APP}"
!define MUI_FINISHPAGE_RUN_FUNCTION LaunchApp
!define MUI_FINISHPAGE_NOREBOOTSUPPORT

!define MUI_LICENSEPAGE_CHECKBOX
!define MUI_LICENSEPAGE_CHECKBOX_TEXT "I understand and accept this notice"
; An update (/UPDATE) skips the welcome, license, folder and finish pages and shows only the progress page.
!define MUI_PAGE_CUSTOMFUNCTION_PRE SkipIfUpdate
!insertmacro MUI_PAGE_WELCOME
!define MUI_PAGE_CUSTOMFUNCTION_PRE SkipIfUpdate
!insertmacro MUI_PAGE_LICENSE "stage\DISCLAIMER.txt"
!define MUI_PAGE_CUSTOMFUNCTION_PRE SkipIfUpdate
!insertmacro MUI_PAGE_DIRECTORY
!define MUI_PAGE_CUSTOMFUNCTION_PRE UpdateHeader
!insertmacro MUI_PAGE_INSTFILES
!define MUI_PAGE_CUSTOMFUNCTION_PRE SkipIfUpdate
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"

Function .onInit
  StrCpy $IsUpdate 0
  ClearErrors
  ${GetOptions} $CMDLINE "/UPDATE" $0
  ${IfNot} ${Errors}
    StrCpy $IsUpdate 1
    SetAutoClose true
  ${EndIf}
FunctionEnd

Function SkipIfUpdate
  ${If} $IsUpdate == 1
    Abort
  ${EndIf}
FunctionEnd

Function UpdateHeader
  ${If} $IsUpdate == 1
    !insertmacro MUI_HEADER_TEXT "Updating ${APP}" "Please wait. ${APP} will close, then open again by itself when this is done (about a minute or two). Your files and settings are kept."
  ${EndIf}
FunctionEnd

Function LaunchApp
  SetOutPath "$INSTDIR"
  Exec '"$INSTDIR\.venv\Scripts\pythonw.exe" "$INSTDIR\desktop.py"'
FunctionEnd

; An update (or a silent run) has no finish page, so open the app again here.
Function .onInstSuccess
  ${If} $IsUpdate == 1
    SetOutPath "$INSTDIR"
    Exec '"$INSTDIR\.venv\Scripts\pythonw.exe" "$INSTDIR\desktop.py"'
  ${Else}
    IfSilent 0 +3
    SetOutPath "$INSTDIR"
    Exec '"$INSTDIR\.venv\Scripts\pythonw.exe" "$INSTDIR\desktop.py"'
  ${EndIf}
FunctionEnd

Function LogStart
  FileOpen $1 "$INSTDIR\setup-log.txt" w
  FileWrite $1 "Setup started. Program files copied and uninstaller registered.$\r$\n"
  FileClose $1
FunctionEnd

Function LogResult
  FileOpen $1 "$INSTDIR\setup-log.txt" a
  FileSeek $1 0 END
  FileWrite $1 "Library install finished with result: $0$\r$\n"
  FileClose $1
FunctionEnd

Function LogDone
  FileOpen $1 "$INSTDIR\setup-log.txt" a
  FileSeek $1 0 END
  FileWrite $1 "Setup completed: shortcuts created.$\r$\n"
  FileClose $1
FunctionEnd

Function MakeShortcuts
  SetOutPath "$INSTDIR"
  CreateDirectory "$SMPROGRAMS\${APP}"
  CreateShortcut "$SMPROGRAMS\${APP}\${APP}.lnk" "$INSTDIR\.venv\Scripts\pythonw.exe" '"$INSTDIR\desktop.py"' "$INSTDIR\icon.ico" 0
  CreateShortcut "$SMPROGRAMS\${APP}\Uninstall ${APP}.lnk" "$INSTDIR\Uninstall.exe"
  CreateShortcut "$DESKTOP\${APP}.lnk" "$INSTDIR\.venv\Scripts\pythonw.exe" '"$INSTDIR\desktop.py"' "$INSTDIR\icon.ico" 0
  FileOpen $1 "$INSTDIR\setup-log.txt" a
  FileSeek $1 0 END
  FileWrite $1 "Shortcuts created (Start menu and Desktop).$\r$\n"
  FileClose $1
FunctionEnd

Section "Install"
  ; close a running copy first: its open files would otherwise block the update or leave a broken install
  nsExec::Exec `powershell -NoProfile -ExecutionPolicy Bypass -Command "Get-CimInstance Win32_Process | Where-Object { $$_.ExecutablePath -like '$INSTDIR\*' } | ForEach-Object { Stop-Process -Id $$_.ProcessId -Force -ErrorAction SilentlyContinue }"`
  Sleep 1500
  SetOutPath "$INSTDIR"
  DetailPrint "Copying program files ..."
  File /r "stage\*.*"
  ; register the uninstaller now, so it exists even if the long step below is interrupted
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  WriteRegStr HKCU "Software\${APP}" "InstallDir" "$INSTDIR"
  WriteRegStr HKCU "${UNKEY}" "DisplayName" "${APP}"
  WriteRegStr HKCU "${UNKEY}" "DisplayVersion" "${VERSION}"
  WriteRegStr HKCU "${UNKEY}" "DisplayIcon" "$INSTDIR\icon.ico"
  WriteRegStr HKCU "${UNKEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "${UNKEY}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
  WriteRegDWORD HKCU "${UNKEY}" "NoModify" 1
  WriteRegDWORD HKCU "${UNKEY}" "NoRepair" 1
  Call LogStart
  ; shortcuts first, so they exist even if the long step below is interrupted
  Call MakeShortcuts

  ${If} $IsUpdate == 1
    DetailPrint "Updating. Checking the audio libraries (already installed, so this is quick) ..."
  ${Else}
    DetailPrint "Downloading Python and the audio libraries. This is the slow part: please wait ..."
  ${EndIf}
  System::Call 'kernel32::SetEnvironmentVariable(t "UNMIX_NOPAUSE", t "1")'
  System::Call 'kernel32::SetEnvironmentVariable(t "PIP_PROGRESS_BAR", t "off")'
  System::Call 'kernel32::SetEnvironmentVariable(t "PYTHONUTF8", t "1")'
  nsExec::ExecToLog '"$SYSDIR\cmd.exe" /c ""$INSTDIR\Install ${APP}.bat""'
  Pop $0
  Call LogResult
  ${If} $0 != "0"
    MessageBox MB_OK|MB_ICONSTOP "Setup could not finish installing the audio libraries (code $0).$\r$\n$\r$\nCheck your internet connection and run setup again. The details above show what went wrong."
    Abort
  ${EndIf}
  ${IfNot} ${FileExists} "$INSTDIR\.venv\Scripts\pythonw.exe"
    MessageBox MB_OK|MB_ICONSTOP "Python was not set up correctly. Please run setup again."
    Abort
  ${EndIf}

  DetailPrint "Creating shortcuts ..."
  Call MakeShortcuts

  DetailPrint "Done."
  Call LogDone
SectionEnd

Section "Uninstall"
  ; close a running copy first: its open files would otherwise block the update or leave a broken install
  nsExec::Exec `powershell -NoProfile -ExecutionPolicy Bypass -Command "Get-CimInstance Win32_Process | Where-Object { $$_.ExecutablePath -like '$INSTDIR\*' } | ForEach-Object { Stop-Process -Id $$_.ProcessId -Force -ErrorAction SilentlyContinue }"`
  Sleep 1500
  DetailPrint "Removing program files (this takes a moment)..."
  ; one fast delete per big folder; deleting file by file is very slow for the Python libraries
  nsExec::Exec 'cmd /c rmdir /s /q "$INSTDIR\.venv"'
  nsExec::Exec 'cmd /c rmdir /s /q "$INSTDIR\.tools"'
  nsExec::Exec 'cmd /c rmdir /s /q "$INSTDIR\stemsplit"'
  RMDir /r "$INSTDIR\.venv"
  RMDir /r "$INSTDIR\.tools"
  RMDir /r "$INSTDIR\stemsplit"
  Delete "$INSTDIR\*.py"
  Delete "$INSTDIR\*.bat"
  Delete "$INSTDIR\*.txt"
  Delete "$INSTDIR\*.md"
  Delete "$INSTDIR\*.ico"
  Delete "$INSTDIR\LICENSE"
  Delete "$INSTDIR\DISCLAIMER.txt"
  Delete "$INSTDIR\splash.html"
  Delete "$INSTDIR\setup-log.txt"
  Delete "$INSTDIR\Uninstall.exe"
  MessageBox MB_YESNO|MB_ICONQUESTION "Also delete your settings (including any MVSEP token) and logs?$\r$\n$\r$\nYour exported audio in Documents is never touched." IDNO keep
  Delete "$INSTDIR\settings.json"
  RMDir /r "$INSTDIR\logs"
  keep:
  MessageBox MB_YESNO|MB_ICONQUESTION|MB_DEFBUTTON2 "Also remove your Hugging Face login and the downloaded SAM Audio model files (several GB)?$\r$\n$\r$\nChoose No if other programs on this computer use your Hugging Face login. If you choose Yes, you will need to sign in again to use SAM Audio." IDNO keephf
  Delete "$PROFILE\.cache\huggingface\token"
  Delete "$PROFILE\.huggingface\token"
  RMDir /r "$PROFILE\.cache\huggingface\hub\models--facebook--sam-audio-small"
  RMDir /r "$PROFILE\.cache\huggingface\hub\models--facebook--sam-audio-base"
  RMDir /r "$PROFILE\.cache\huggingface\hub\models--facebook--sam-audio-large"
  keephf:
  RMDir "$INSTDIR"
  Delete "$SMPROGRAMS\${APP}\${APP}.lnk"
  Delete "$SMPROGRAMS\${APP}\Uninstall ${APP}.lnk"
  RMDir "$SMPROGRAMS\${APP}"
  Delete "$DESKTOP\${APP}.lnk"
  DeleteRegKey HKCU "${UNKEY}"
  DeleteRegKey HKCU "Software\${APP}"
SectionEnd
