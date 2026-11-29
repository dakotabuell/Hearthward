; The Windows installer for Hearthward, made with NSIS by tools/package.sh windows-x86_64
; from the exported build in build/windows-x86_64/, which passes:
;   VERSION  the game's version (tools/version.sh), such as 0.1.0
;   OUTFILE  the installer to write
;   ICON     its icon (packaging/windows/hearthward.ico, from tools/make_icons.gd)
;   LISTS    a folder with install.nsh and uninstall.nsh, the build's files to install and to
;            remove again, and LICENSE.txt, the license with Windows line endings
;
; It installs the game for everyone, in Program Files, with a shortcut in the Start menu and,
; unless unticked, one on the desktop, and registers it in Settings > Apps, where it can be
; uninstalled. A newer version installs over an older one, in the same folder. Uninstalling
; removes what it installed and nothing else: the player's saves and settings, in
; %APPDATA%\Godot\app_userdata\Hearthward, stay. Run it with /S to install silently, and the
; uninstaller with /S to uninstall silently.

Unicode true
ManifestDPIAware true
; zlib, under the same license as NSIS itself, which asks nothing of the installers it
; makes (NSIS's LZMA would make them smaller, but comes under the Common Public License).
SetCompressor /SOLID zlib
RequestExecutionLevel admin

!include "MUI2.nsh"
!include "x64.nsh"
!include "FileFunc.nsh"

!define NAME "Hearthward"
!define PUBLISHER "The Hearthward contributors"
!define HOMEPAGE "https://github.com/dakotabuell/Hearthward"
!define UNINSTALL_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\${NAME}"

Name "${NAME}"
OutFile "${OUTFILE}"
InstallDir "$PROGRAMFILES64\${NAME}"
BrandingText "${NAME} ${VERSION}"

VIProductVersion "${VERSION}.0"
VIAddVersionKey "ProductName" "${NAME}"
VIAddVersionKey "ProductVersion" "${VERSION}"
VIAddVersionKey "FileVersion" "${VERSION}"
VIAddVersionKey "FileDescription" "${NAME} ${VERSION} Setup"
VIAddVersionKey "CompanyName" "${PUBLISHER}"
VIAddVersionKey "LegalCopyright" "Copyright (c) 2026 ${PUBLISHER}"

!define MUI_ICON "${ICON}"
!define MUI_UNICON "${ICON}"
!define MUI_ABORTWARNING
!define MUI_COMPONENTSPAGE_NODESC
; The license is for reading, not agreeing to: the MIT License asks nothing of a player.
!define MUI_LICENSEPAGE_TEXT_TOP "${NAME} is free software, released under the MIT License:"
!define MUI_LICENSEPAGE_TEXT_BOTTOM "You don't need to accept it to play. Press Next to continue."
!define MUI_LICENSEPAGE_BUTTON "$(^NextBtn)"
!define MUI_FINISHPAGE_RUN "$INSTDIR\${NAME}.exe"

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_LICENSE "${LISTS}/LICENSE.txt"
!insertmacro MUI_PAGE_COMPONENTS
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH

!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES

!insertmacro MUI_LANGUAGE "English"

Function .onInit
	${IfNot} ${RunningX64}
		MessageBox MB_ICONSTOP "${NAME} needs 64-bit Windows." /SD IDOK
		Abort
	${EndIf}
	SetRegView 64
	SetShellVarContext all
	; Over an earlier install, in its folder.
	ReadRegStr $0 HKLM "${UNINSTALL_KEY}" "InstallLocation"
	${If} $0 != ""
		StrCpy $INSTDIR $0
	${EndIf}
FunctionEnd

Function un.onInit
	SetRegView 64
	SetShellVarContext all
FunctionEnd

Section "${NAME}" SectionGame
	SectionIn RO
	SetOutPath "$INSTDIR"
	!include "${LISTS}/install.nsh"
	WriteUninstaller "$INSTDIR\Uninstall.exe"
	CreateShortcut "$SMPROGRAMS\${NAME}.lnk" "$INSTDIR\${NAME}.exe"
	WriteRegStr HKLM "${UNINSTALL_KEY}" "DisplayName" "${NAME}"
	WriteRegStr HKLM "${UNINSTALL_KEY}" "DisplayVersion" "${VERSION}"
	WriteRegStr HKLM "${UNINSTALL_KEY}" "Publisher" "${PUBLISHER}"
	WriteRegStr HKLM "${UNINSTALL_KEY}" "URLInfoAbout" "${HOMEPAGE}"
	WriteRegStr HKLM "${UNINSTALL_KEY}" "DisplayIcon" "$INSTDIR\${NAME}.exe"
	WriteRegStr HKLM "${UNINSTALL_KEY}" "InstallLocation" "$INSTDIR"
	WriteRegStr HKLM "${UNINSTALL_KEY}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
	WriteRegStr HKLM "${UNINSTALL_KEY}" "QuietUninstallString" '"$INSTDIR\Uninstall.exe" /S'
	WriteRegDWORD HKLM "${UNINSTALL_KEY}" "NoModify" 1
	WriteRegDWORD HKLM "${UNINSTALL_KEY}" "NoRepair" 1
	${GetSize} "$INSTDIR" "/S=0K" $0 $1 $2
	IntFmt $0 "0x%08X" $0
	WriteRegDWORD HKLM "${UNINSTALL_KEY}" "EstimatedSize" "$0"
SectionEnd

Section "Desktop shortcut" SectionDesktop
	CreateShortcut "$DESKTOP\${NAME}.lnk" "$INSTDIR\${NAME}.exe"
SectionEnd

Section "Uninstall"
	!include "${LISTS}/uninstall.nsh"
	Delete "$INSTDIR\Uninstall.exe"
	RMDir "$INSTDIR"
	Delete "$SMPROGRAMS\${NAME}.lnk"
	Delete "$DESKTOP\${NAME}.lnk"
	DeleteRegKey HKLM "${UNINSTALL_KEY}"
SectionEnd
