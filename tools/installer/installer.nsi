; Packs the Windows build into an installer. release.yml passes the four paths:
; makensis -DVERSION=v0.7.0 -DFROM=<folder of the build> -DICON=<file.ico> -DSETUP=<installer.exe> installer.nsi

Unicode true
!include LogicLib.nsh
!include MUI2.nsh

!define GAME "Yet-to-be JoJo's RPG"
; Fixed and not a choice, because an update and the uninstaller delete all of it.
!define HOME "$LOCALAPPDATA\Programs\jojo-rpg"
!define SHORTCUT "$SMPROGRAMS\${GAME}.lnk"
!define ENTRY "Software\Microsoft\Windows\CurrentVersion\Uninstall\jojo-rpg"

Name "${GAME}"
OutFile "${SETUP}"
; For one user, so Windows asks for no administrator.
RequestExecutionLevel user
SetCompressor /SOLID lzma

!define MUI_ICON "${ICON}"
!define MUI_UNICON "${ICON}"
!define MUI_WELCOMEFINISHPAGE_BITMAP side.bmp
!define MUI_WELCOMEPAGE_TEXT "This installs version ${VERSION} for you alone. Settings from an earlier version are kept.$\r$\n$\r$\nAn unofficial, non-commercial fan project, not affiliated with Hirohiko Araki or Shueisha."
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_INSTFILES
!define MUI_FINISHPAGE_RUN "${HOME}\jojo-rpg.exe"
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"

!macro REMOVE_GAME
  ; Windows keeps the file of a running game, and then nothing else may go either.
  Delete "${HOME}\jojo-rpg.exe"
  ${If} ${FileExists} "${HOME}\jojo-rpg.exe"
    Abort "The game is still running. Close it and try again."
  ${EndIf}
  RMDir /r "${HOME}"
!macroend

Section
  !insertmacro REMOVE_GAME
  SetOutPath "${HOME}"
  File /r "${FROM}/*"
  WriteUninstaller "${HOME}\uninstall.exe"
  CreateShortcut "${SHORTCUT}" "${HOME}\jojo-rpg.exe"
  WriteRegStr HKCU "${ENTRY}" "DisplayName" "${GAME}"
  WriteRegStr HKCU "${ENTRY}" "DisplayVersion" "${VERSION}"
  WriteRegStr HKCU "${ENTRY}" "DisplayIcon" "${HOME}\jojo-rpg.exe"
  WriteRegStr HKCU "${ENTRY}" "UninstallString" '"${HOME}\uninstall.exe"'
  WriteRegDWORD HKCU "${ENTRY}" "NoModify" 1
  WriteRegDWORD HKCU "${ENTRY}" "NoRepair" 1
SectionEnd

Section "Uninstall"
  !insertmacro REMOVE_GAME
  Delete "${SHORTCUT}"
  DeleteRegKey HKCU "${ENTRY}"
SectionEnd
