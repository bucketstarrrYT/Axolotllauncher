!include LogicLib.nsh

!ifdef MAINBINARYNAME
  !define AXOLOTL_MAIN_EXE "${MAINBINARYNAME}.exe"
!else
  !define AXOLOTL_MAIN_EXE "axolotl-launcher.exe"
!endif

!define AXOLOTL_ASIDE ".axolotl-old"
!define AXOLOTL_STAGED ".axolotl-setup"

Var AxolotlAttempt
Var AxolotlProbe
Var AxolotlAside
Var AxolotlExitCode
Var AxolotlGameRoot
Var AxolotlIndex
Var AxolotlName
Var AxolotlPrefix
Var AxolotlLen
Var AxolotlWipe
Var AxolotlFind
Var AxolotlEntry
Var AxolotlWv2
Var AxolotlWv2Find
Var AxolotlWv2Entry

; NSIS aborts the install with "Error opening file for writing" whenever the
; target is still held: the app running from the tray, an elevated instance the
; per-user installer may not terminate, a virus scanner reading the previous
; build, or a read-only attribute left by one of them. Retrying opens the same
; handle and fails again, so the file is freed here instead: attributes cleared,
; the app asked to quit, then forced, and as a last resort the locked file is
; renamed aside — Windows allows renaming a running image — and removed on the
; next reboot. The installer writes a fresh binary either way.
!macro AxolotlFreeFile _file
  ${If} ${FileExists} "${_file}"
    SetFileAttributes "${_file}" NORMAL
    StrCpy $AxolotlAttempt 0
    ${Do}
      ClearErrors
      FileOpen $AxolotlProbe "${_file}" a
      ${IfNot} ${Errors}
        FileClose $AxolotlProbe
        ${Break}
      ${EndIf}
      ${If} $AxolotlAttempt == 0
        nsExec::Exec 'taskkill /IM "${AXOLOTL_MAIN_EXE}"'
        Pop $AxolotlExitCode
      ${ElseIf} $AxolotlAttempt == 2
        nsExec::Exec 'taskkill /F /IM "${AXOLOTL_MAIN_EXE}"'
        Pop $AxolotlExitCode
      ${ElseIf} $AxolotlAttempt == 4
        StrCpy $AxolotlAside "${_file}${AXOLOTL_ASIDE}"
        Delete "$AxolotlAside"
        ClearErrors
        Rename "${_file}" "$AxolotlAside"
        ${IfNot} ${Errors}
          Delete /REBOOTOK "$AxolotlAside"
          ${Break}
        ${EndIf}
      ${ElseIf} $AxolotlAttempt == 5
        StrCpy $AxolotlAside "${_file}${AXOLOTL_ASIDE}2"
        Delete "$AxolotlAside"
        ClearErrors
        Rename "${_file}" "$AxolotlAside"
        ${IfNot} ${Errors}
          Delete /REBOOTOK "$AxolotlAside"
        ${EndIf}
        ${Break}
      ${EndIf}
      Sleep 600
      IntOp $AxolotlAttempt $AxolotlAttempt + 1
    ${Loop}
  ${EndIf}
!macroend

!macro AxolotlFreeInstallDir
  !insertmacro AxolotlFreeFile "$INSTDIR\${AXOLOTL_MAIN_EXE}"
  !insertmacro AxolotlFreeFile "$INSTDIR\WebView2Loader.dll"
  !insertmacro AxolotlFreeFile "$INSTDIR\uninstall.exe"
!macroend

; WebView2 Runtime. Tauri's own section (webviewInstallMode) looked at one registry
; value only and aborted the WHOLE install when it could not download or run
; Microsoft's installer: players with a working runtime whose registration was
; trimmed (Edge removal scripts, «lite» Windows builds, cleaners) got «Failed to
; install WebView2» and no launcher at all. It is off (tauri.conf.json: skip) and
; done here: any registration naming a real version counts, files on disk save a
; failed repair from a false alarm, and a failure never stops the install. A
; launcher that then cannot open its window says so itself (engine/core/crash.rs).
!define AXOLOTL_WV2_GUID "{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}"
!define AXOLOTL_WV2_CLIENT "Microsoft\EdgeUpdate\Clients\${AXOLOTL_WV2_GUID}"
!define AXOLOTL_WV2_URL "https://go.microsoft.com/fwlink/p/?LinkId=2124703"
!define AXOLOTL_WV2_PAGE "https://developer.microsoft.com/microsoft-edge/webview2/"

; A version in the registration; «0.0.0.0» is what Microsoft writes for «not installed».
!macro AxolotlWv2Version _root _key
  ${If} $AxolotlWv2 == ""
  ${OrIf} $AxolotlWv2 == "0.0.0.0"
    ReadRegStr $AxolotlWv2 ${_root} "${_key}" "pv"
  ${EndIf}
!macroend

; $AxolotlWv2Entry = "1" when msedgewebview2.exe is in a version folder under _dir.
!macro AxolotlWv2Files _dir
  ${If} $AxolotlWv2Entry != "1"
    ClearErrors
    FindFirst $AxolotlWv2Find $AxolotlWv2 "${_dir}\*"
    ${DoUntil} ${Errors}
      ${If} $AxolotlWv2 != "."
      ${AndIf} $AxolotlWv2 != ".."
      ${AndIf} ${FileExists} "${_dir}\$AxolotlWv2\msedgewebview2.exe"
        StrCpy $AxolotlWv2Entry "1"
        ${Break}
      ${EndIf}
      ClearErrors
      FindNext $AxolotlWv2Find $AxolotlWv2
    ${Loop}
    FindClose $AxolotlWv2Find
  ${EndIf}
!macroend

!macro AxolotlEnsureWebView2
  ${If} $UpdateMode <> 1
    StrCpy $AxolotlWv2 ""
    !insertmacro AxolotlWv2Version HKLM "SOFTWARE\WOW6432Node\${AXOLOTL_WV2_CLIENT}"
    !insertmacro AxolotlWv2Version HKLM "SOFTWARE\${AXOLOTL_WV2_CLIENT}"
    !insertmacro AxolotlWv2Version HKCU "SOFTWARE\${AXOLOTL_WV2_CLIENT}"
    ${If} $AxolotlWv2 == ""
    ${OrIf} $AxolotlWv2 == "0.0.0.0"
      DetailPrint "WebView2 Runtime is not registered, installing it"
      InitPluginsDir
      Delete "$PLUGINSDIR\MicrosoftEdgeWebview2Setup.exe"
      ; urlmon speaks HTTPS and follows the system proxy; NSISdl is the fallback.
      System::Call 'urlmon::URLDownloadToFileW(p 0, w "${AXOLOTL_WV2_URL}", w "$PLUGINSDIR\MicrosoftEdgeWebview2Setup.exe", i 0, p 0) i .s'
      Pop $AxolotlExitCode
      ${IfNot} ${FileExists} "$PLUGINSDIR\MicrosoftEdgeWebview2Setup.exe"
        NSISdl::download "${AXOLOTL_WV2_URL}" "$PLUGINSDIR\MicrosoftEdgeWebview2Setup.exe"
        Pop $AxolotlExitCode
      ${EndIf}
      StrCpy $AxolotlExitCode "1"
      ${If} ${FileExists} "$PLUGINSDIR\MicrosoftEdgeWebview2Setup.exe"
        ExecWait '"$PLUGINSDIR\MicrosoftEdgeWebview2Setup.exe" /silent /install' $AxolotlExitCode
      ${EndIf}
      ${If} $AxolotlExitCode = 0
        DetailPrint "WebView2 Runtime installed"
      ${Else}
        DetailPrint "WebView2 Runtime was not installed (code $AxolotlExitCode), the launcher install goes on"
        StrCpy $AxolotlWv2Entry ""
        !insertmacro AxolotlWv2Files "$PROGRAMFILES32\Microsoft\EdgeWebView\Application"
        !insertmacro AxolotlWv2Files "$PROGRAMFILES64\Microsoft\EdgeWebView\Application"
        !insertmacro AxolotlWv2Files "$LOCALAPPDATA\Microsoft\EdgeWebView\Application"
        ; The runtime is on disk: the repair failed, the launcher will most likely open anyway.
        ${If} $AxolotlWv2Entry != "1"
        ${AndIfNot} ${Silent}
        ${AndIf} $PassiveMode <> 1
          ${If} $LANGUAGE = 1049
            MessageBox MB_YESNO|MB_ICONEXCLAMATION "Не удалось установить компонент Microsoft WebView2 — без него окно лаунчера не откроется. Установка лаунчера продолжится.$\n$\nОткрыть страницу WebView2, чтобы поставить его вручную?" IDNO axolotl_wv2_done
          ${Else}
            MessageBox MB_YESNO|MB_ICONEXCLAMATION "Microsoft WebView2 could not be installed, and the launcher window will not open without it. The launcher install goes on.$\n$\nOpen the WebView2 page to install it by hand?" IDNO axolotl_wv2_done
          ${EndIf}
          ExecShell "open" "${AXOLOTL_WV2_PAGE}"
          axolotl_wv2_done:
        ${EndIf}
      ${EndIf}
    ${EndIf}
  ${EndIf}
!macroend

; Tauri's own File instruction opens the installed exe for writing first and fills it
; only after the whole archive is unpacked: for 6 seconds on a fast machine, much longer
; on an HDD, the launcher on disk is a 0-byte file. Updates go in when the player quits,
; often right before the PC is turned off, and an installer killed in that window leaves
; an exe Windows refuses to start («Невозможно запустить это приложение на вашем ПК»,
; reports of 10.10-24.11.2026). So the new exe is written under another name while the
; old one stays whole, is flushed to disk, and takes the name in one rename. The same
; source named twice costs no size: NSIS stores equal data once.
!macro AxolotlStageMainExe
  !ifdef MAINBINARYSRCPATH
    SetOverwrite try
    ClearErrors
    File "/oname=${AXOLOTL_MAIN_EXE}${AXOLOTL_STAGED}" "${MAINBINARYSRCPATH}"
    ${If} ${Errors}
      ; Another installer holds the file. The installed launcher works: an update leaves it alone.
      ${If} $UpdateMode = 1
      ${AndIf} ${FileExists} "$INSTDIR\${AXOLOTL_MAIN_EXE}"
        SetErrorLevel 2
        Quit
      ${EndIf}
    ${Else}
      System::Call 'kernel32::CreateFileW(w "$INSTDIR\${AXOLOTL_MAIN_EXE}${AXOLOTL_STAGED}", i 0x40000000, i 7, p 0, i 3, i 0x80, p 0) p .s'
      Pop $AxolotlProbe
      ${If} $AxolotlProbe <> -1
        System::Call 'kernel32::FlushFileBuffers(p $AxolotlProbe)'
        System::Call 'kernel32::CloseHandle(p $AxolotlProbe)'
      ${EndIf}
    ${EndIf}
  !endif
!macroend

; 9 = MOVEFILE_REPLACE_EXISTING | MOVEFILE_WRITE_THROUGH. A scanner may still be reading
; the fresh file, hence the retries. The file keeps the time stamp of the packed exe, so
; «ifdiff» makes Tauri's own File skip it; if the rename never worked, the stamps differ
; and File writes the exe the old way.
!macro AxolotlPlaceMainExe
  !ifdef MAINBINARYSRCPATH
    ${If} ${FileExists} "$INSTDIR\${AXOLOTL_MAIN_EXE}${AXOLOTL_STAGED}"
      StrCpy $AxolotlAttempt 0
      ${Do}
        System::Call 'kernel32::MoveFileExW(w "$INSTDIR\${AXOLOTL_MAIN_EXE}${AXOLOTL_STAGED}", w "$INSTDIR\${AXOLOTL_MAIN_EXE}", i 9) i .s'
        Pop $AxolotlExitCode
        ${If} $AxolotlExitCode <> 0
          ${Break}
        ${EndIf}
        IntOp $AxolotlAttempt $AxolotlAttempt + 1
        ${If} $AxolotlAttempt >= 10
          ${Break}
        ${EndIf}
        Sleep 500
      ${Loop}
    ${EndIf}
    SetOverwrite ifdiff
  !endif
!macroend

!macro NSIS_HOOK_PREINSTALL
  !insertmacro AxolotlStageMainExe
  !insertmacro AxolotlFreeInstallDir
  !insertmacro AxolotlPlaceMainExe
  !insertmacro AxolotlEnsureWebView2
!macroend

!macro NSIS_HOOK_POSTINSTALL
  Delete /REBOOTOK "$INSTDIR\*${AXOLOTL_ASIDE}*"
  Delete "$INSTDIR\${AXOLOTL_MAIN_EXE}${AXOLOTL_STAGED}"
!macroend

; The game folder the player picked lives in game-root.txt inside the app data,
; read before the uninstall removes anything.
!macro AxolotlReadGameRoot
  SetShellVarContext current
  StrCpy $AxolotlGameRoot ""
  ClearErrors
  FileOpen $AxolotlProbe "$APPDATA\com.bucketstar.axolotllauncher\game-root.txt" r
  ${IfNot} ${Errors}
    FileRead $AxolotlProbe $AxolotlGameRoot
    FileClose $AxolotlProbe
  ${EndIf}
  ; Trim the line break.
  ${Do}
    StrCpy $AxolotlName $AxolotlGameRoot 1 -1
    ${If} $AxolotlName == "$\r"
    ${OrIf} $AxolotlName == "$\n"
      StrCpy $AxolotlGameRoot $AxolotlGameRoot -1
    ${Else}
      ${Break}
    ${EndIf}
  ${Loop}
!macroend

; Graphics card choices the launcher wrote for its own java (engine/game/gpu.rs) are
; values named by the java path under UserGpuPreferences: remove the ones under
; _prefix only. Deleting shifts the index, so it only moves on a kept value.
!macro AxolotlDropGpuPrefs _prefix
  StrCpy $AxolotlPrefix "${_prefix}"
  StrLen $AxolotlLen $AxolotlPrefix
  ${If} $AxolotlLen > 3
    StrCpy $AxolotlIndex 0
    ${Do}
      ClearErrors
      EnumRegValue $AxolotlName HKCU "Software\Microsoft\DirectX\UserGpuPreferences" $AxolotlIndex
      ${If} ${Errors}
      ${OrIf} $AxolotlName == ""
        ${Break}
      ${EndIf}
      StrCpy $AxolotlProbe $AxolotlName $AxolotlLen
      ${If} $AxolotlProbe == $AxolotlPrefix
        DeleteRegValue HKCU "Software\Microsoft\DirectX\UserGpuPreferences" $AxolotlName
      ${Else}
        IntOp $AxolotlIndex $AxolotlIndex + 1
      ${EndIf}
    ${Loop}
  ${EndIf}
!macroend

; Empties _dir except the entries named _keep1/_keep2/_keep3 («-» keeps nothing more).
!macro AxolotlWipeDirExcept _dir _keep1 _keep2 _keep3
  ClearErrors
  FindFirst $AxolotlFind $AxolotlEntry "${_dir}\*"
  ${DoUntil} ${Errors}
    ${If} $AxolotlEntry != "."
    ${AndIf} $AxolotlEntry != ".."
    ${AndIf} $AxolotlEntry != "${_keep1}"
    ${AndIf} $AxolotlEntry != "${_keep2}"
    ${AndIf} $AxolotlEntry != "${_keep3}"
      ${If} ${FileExists} "${_dir}\$AxolotlEntry\*"
        RmDir /r "${_dir}\$AxolotlEntry"
      ${Else}
        Delete "${_dir}\$AxolotlEntry"
      ${EndIf}
    ${EndIf}
    ClearErrors
    FindNext $AxolotlFind $AxolotlEntry
  ${Loop}
  FindClose $AxolotlFind
!macroend

; The «delete app data» box stands for accounts, settings and caches, but Tauri's own
; handling removes the whole app data folder, and with it the default game folder:
; a player reinstalling the launcher lost builds and worlds played for weeks. The
; box is taken over before Tauri acts on it and the same folders are emptied here,
; keeping the builds (minecraft\profiles), their list and the pointer to a game
; folder picked by hand. The launcher adopts kept build folders on the next start.
!macro AxolotlWipeKeepingBuilds _roaming _local
  RmDir /r "${_local}"
  !insertmacro AxolotlWipeDirExcept "${_roaming}" "minecraft" "profiles.json" "game-root.txt"
  !insertmacro AxolotlWipeDirExcept "${_roaming}\minecraft" "profiles" "-" "-"
  RmDir "${_roaming}\minecraft"
  RmDir "${_roaming}"
!macroend

; What the uninstaller always removes, «delete app data» box or not: the WebView2
; caches (never the page's own storage), the autostart entries, the axolotl:// link
; if it still points here and the GPU choices for our java. Accounts and settings
; stay unless the player ticks the box; builds and worlds stay always. The page keeps the
; account list, the statistics opt-out and its other settings in WebView2's Local
; Storage and IndexedDB, so those folders are left alone here. A game folder picked
; by hand is never removed — it may be shared with another launcher. Updates
; (/UPDATE) keep everything.
!macro AxolotlCleanTraces
  ${If} $UpdateMode <> 1
    SetShellVarContext current
    RmDir /r "$LOCALAPPDATA\com.bucketstar.axolotllauncher\EBWebView\Default\Cache"
    RmDir /r "$LOCALAPPDATA\com.bucketstar.axolotllauncher\EBWebView\Default\Code Cache"
    RmDir /r "$LOCALAPPDATA\com.bucketstar.axolotllauncher\EBWebView\Default\GPUCache"
    RmDir /r "$LOCALAPPDATA\com.bucketstar.axolotllauncher\EBWebView\Default\DawnGraphiteCache"
    RmDir /r "$LOCALAPPDATA\com.bucketstar.axolotllauncher\EBWebView\Default\DawnWebGPUCache"
    RmDir /r "$LOCALAPPDATA\com.bucketstar.axolotllauncher\EBWebView\Default\Service Worker\CacheStorage"
    RmDir /r "$LOCALAPPDATA\com.bucketstar.axolotllauncher\EBWebView\GrShaderCache"
    RmDir /r "$LOCALAPPDATA\com.bucketstar.axolotllauncher\EBWebView\GraphiteDawnCache"
    RmDir /r "$LOCALAPPDATA\com.bucketstar.axolotllauncher\EBWebView\ShaderCache"
    RmDir /r "$APPDATA\com.bucketstar.axolotllauncher\tmp"
    ; The notification id the launcher registers for toasts when there is no Start menu shortcut.
    DeleteRegKey HKCU "Software\Classes\AppUserModelId\com.bucketstar.axolotllauncher"
    DeleteRegValue HKCU "Software\Microsoft\Windows\CurrentVersion\Run" "AxolotlLauncher"
    DeleteRegValue HKCU "Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run" "AxolotlLauncher"
    ReadRegStr $AxolotlName HKCU "Software\Classes\axolotl\shell\open\command" ""
    StrCpy $AxolotlPrefix "$\"$INSTDIR\${AXOLOTL_MAIN_EXE}$\""
    StrLen $AxolotlLen $AxolotlPrefix
    StrCpy $AxolotlProbe $AxolotlName $AxolotlLen
    ${If} $AxolotlProbe == $AxolotlPrefix
      DeleteRegKey HKCU "Software\Classes\axolotl"
    ${EndIf}
    !insertmacro AxolotlDropGpuPrefs "$APPDATA\com.bucketstar.axolotllauncher\"
    ${If} $AxolotlGameRoot != ""
      ; Only the launcher's own java folder: a shared root such as D:\Games\ holds
      ; other launchers' java too, and their graphics choices are not ours to drop.
      !insertmacro AxolotlDropGpuPrefs "$AxolotlGameRoot\runtime\"
    ${EndIf}
  ${EndIf}
!macroend

!macro NSIS_HOOK_PREUNINSTALL
  StrCpy $AxolotlWipe 0
  ${If} $DeleteAppDataCheckboxState = 1
  ${AndIf} $UpdateMode <> 1
    StrCpy $DeleteAppDataCheckboxState 0
    StrCpy $AxolotlWipe 1
  ${EndIf}
  !insertmacro AxolotlReadGameRoot
  !insertmacro AxolotlFreeInstallDir

!macroend

!macro NSIS_HOOK_POSTUNINSTALL
  Delete /REBOOTOK "$INSTDIR\*${AXOLOTL_ASIDE}*"
  Delete "$INSTDIR\${AXOLOTL_MAIN_EXE}${AXOLOTL_STAGED}"
  !insertmacro AxolotlCleanTraces
  ${If} $AxolotlWipe = 1
    SetShellVarContext current
    !insertmacro AxolotlWipeKeepingBuilds "$APPDATA\com.bucketstar.axolotllauncher" "$LOCALAPPDATA\com.bucketstar.axolotllauncher"
  ${EndIf}
!macroend
