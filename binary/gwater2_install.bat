@echo off
setlocal EnableExtensions DisableDelayedExpansion
title GWater2 Installer

rem ------------------------- SETTINGS -------------------------

rem For a new release change only the version
set "gw2_version=1.1"
set "gw2_repo=https://github.com/meetric1/gwater2"
set "gw2_module_url=%gw2_repo%/releases/download/v%gw2_version%/gwater2_%gw2_version%.zip"
set "gw2_source_url=%gw2_repo%/archive/refs/tags/v%gw2_version%.zip"

rem Root folder in the source archive, and the folders which make the addon content
set "gw2_source_dir=source\gwater2-%gw2_version%"
set "gw2_folders=lua materials models resource sound data_static"
set "gw2_workshop_id=3403736992"

rem ------------------------- MAIN -------------------------

rem Save this first: %~dp0 may change together with the current folder
set "script_dir=%~dp0"
set "work_dir=%TEMP%\gwater2_install_%RANDOM%%RANDOM%"
set "error="
set "failed="

mkdir "%work_dir%"
pushd "%work_dir%"
call :main
set "result=%errorlevel%"
popd
rmdir /s /q "%work_dir%"

echo.
if not "%result%"=="0" echo ERROR: %error%
pause
exit /b %result%

:main
set "error=GMod was not found. Please download the .zip and install gwater2 manually"
call :find_gmod
if not defined gmod_dir exit /b 1
set "addon_dir=%gmod_dir%\garrysmod\addons\gwater2"
set "workshop_dir=%gmod_dir%\..\..\workshop\content\4000\%gw2_workshop_id%"
call :check_content

:menu
echo.
echo Detected Directory: "%gmod_dir%"
echo Make sure to close GMod before running the installer.
echo.
echo Select an option (Type 1 or 2 and hit enter):
echo 1) install
echo 2) uninstall
set "choice="
set /p "choice=> "
if "%choice%"=="1" goto install
if "%choice%"=="2" goto uninstall
echo Invalid option. Valid options are: 1, 2
goto menu

rem ------------------------- INSTALL -------------------------

:install
rem Download everything first, so a failure leaves the current install untouched
call :download module "%gw2_module_url%"
if errorlevel 1 exit /b 1
if defined need_content call :download source "%gw2_source_url%"
if errorlevel 1 exit /b 1

call :delete_addon
if defined failed exit /b 1

call :copy module "%gmod_dir%"
if errorlevel 1 exit /b 1
if defined need_content for %%F in (%gw2_folders%) do (
  call :copy "%gw2_source_dir%\%%F" "%addon_dir%\%%F"
  if errorlevel 1 exit /b 1
)

echo.
echo Finished Install
if defined need_content (
  echo If you subscribe to the workshop version later, run this installer again.
) else (
  echo Only the binary module was installed. The addon content is already present.
)
exit /b 0

rem ------------------------- UNINSTALL -------------------------

:uninstall
call :delete_addon
for %%F in (
  "garrysmod\lua\bin\gmcl_gwater2_win32.dll"
  "garrysmod\lua\bin\gmcl_gwater2_win64.dll"
  "garrysmod\lua\bin\gmcl_gwater2_main_win32.dll"
  "garrysmod\lua\bin\gmcl_gwater2_main_win64.dll"
  "garrysmod\shaders\fxc\GWaterFinalpass_ps30.vcs"
  "garrysmod\shaders\fxc\GWaterFinalpass_vs30.vcs"
  "garrysmod\shaders\fxc\GWaterNormals_ps30.vcs"
  "garrysmod\shaders\fxc\GWaterNormals_vs30.vcs"
  "garrysmod\shaders\fxc\GWaterSmooth_ps30.vcs"
  "garrysmod\shaders\fxc\GWaterVolumetric_ps30.vcs"
  "garrysmod\shaders\fxc\GWaterVolumetric_vs30.vcs"
  "amd_ags_x64.dll"
  "amd_ags_x86.dll"
  "GFSDK_Aftermath_Lib.x64.dll"
  "GFSDK_Aftermath_Lib.x86.dll"
  "NvFlexExtReleaseD3D_x64.dll"
  "NvFlexExtReleaseD3D_x86.dll"
  "NvFlexReleaseD3D_x64.dll"
  "NvFlexReleaseD3D_x86.dll"
  "nvToolsExt32_1.dll"
  "nvToolsExt64_1.dll"
) do call :delete_file "%gmod_dir%\%%~F"
if defined failed exit /b 1

echo.
echo Finished Uninstall
exit /b 0

rem ------------------------- FILES -------------------------

rem Download an archive and extract it in the work folder. PowerShell shows the progress
rem   %1 - folder name, %2 - archive URL
:download
echo.
echo Downloading %~1...
set "error=Downloading or extracting %~1 failed"
powershell -NoProfile -Command ^
  "$ErrorActionPreference = 'Stop';" ^
  "[Net.ServicePointManager]::SecurityProtocol = 'Tls12';" ^
  "Invoke-WebRequest '%~2' -OutFile '%~1.zip' -UseBasicParsing;" ^
  "Expand-Archive '%~1.zip' '%~1'"
if errorlevel 1 exit /b 1
exit /b 0

rem Copy a folder and show every copied file
rem   %1 - source inside the work folder, %2 - target folder
:copy
echo.
echo Installing in "%~2"
set "error=Some files could not be copied. Is GMod still running?"
xcopy "%~1" "%~2" /e /i /y
if errorlevel 1 exit /b 1
exit /b 0

rem Delete a file and show its path
rem   %1 - full path
:delete_file
if not exist "%~1" exit /b 0
echo Deleting "%~1"
del /q "%~1"
if exist "%~1" call :delete_failed "%~1"
exit /b 0

rem Delete a folder and show every file in it
rem   %1 - full path
:delete_folder
if not exist "%~1" exit /b 0
for /r "%~1" %%A in (*) do echo Deleting "%%A"
rmdir /s /q "%~1"
if exist "%~1" call :delete_failed "%~1"
exit /b 0

:delete_failed
echo Could not delete "%~1"
set "error=Some files could not be deleted. Is GMod still running?"
set "failed=1"
exit /b 0

rem ------------------------- ADDON CONTENT -------------------------

rem Define "is_checkout" when the addon folder is a source checkout, which must be
rem kept. This script may be running from there (addons\gwater2\binary).
rem Define "need_content" unless a checkout or the workshop already provides it
:check_content
set "is_checkout="
if exist "%addon_dir%\.git" set "is_checkout=1"
if exist "%addon_dir%\binary\gwater2_install.bat" set "is_checkout=1"
set "need_content=1"
if defined is_checkout set "need_content="
if exist "%workshop_dir%\*.gma" set "need_content="
exit /b 0

:delete_addon
echo.
if defined is_checkout (
  echo Keeping the source files in "%addon_dir%"
) else (
  call :delete_folder "%addon_dir%"
)
exit /b 0

rem ------------------------- GMOD LOCATION -------------------------

rem Define "gmod_dir". The first match wins
:find_gmod
set "gmod_dir="
echo Searching for GMod...

rem The script folder and its parents, up from addons\gwater2\binary
for %%P in (. .. ..\.. ..\..\.. ..\..\..\..) do for %%A in ("%script_dir%%%P") do call :try_gmod "%%~fA"

rem libraryfolders.vdf is UTF-8, so switch the code page for non-latin paths
for /f "tokens=2 delims=:." %%A in ('chcp') do set "code_page=%%A"
chcp 65001 >nul
for /f "tokens=2*" %%A in ('reg query "HKCU\Software\Valve\Steam\ActiveProcess" /v SteamClientDll 2^>nul') do call :try_steam "%%~dpB"
for /f "tokens=2*" %%A in ('reg query "HKCU\Software\Valve\Steam" /v SteamPath 2^>nul') do call :try_steam "%%~fB\"
for /f "tokens=2*" %%A in ('reg query "HKLM\SOFTWARE\WOW6432Node\Valve\Steam" /v InstallPath 2^>nul') do call :try_steam "%%~fB\"
chcp %code_page% >nul
exit /b 0

rem Try every library of a Steam installation
rem   %1 - Steam folder ending with a slash
:try_steam
if defined gmod_dir exit /b 0
if not exist "%~1config\libraryfolders.vdf" exit /b 0
for /f "usebackq tokens=1*" %%A in ("%~1config\libraryfolders.vdf") do if "%%~A"=="path" call :try_library "%%~B"
exit /b 0

rem   %1 - library folder with double slashes, as written in the .vdf
:try_library
set "library=%~1"
call :try_gmod "%library:\\=\%\steamapps\common\GarrysMod"
exit /b 0

:try_gmod
if defined gmod_dir exit /b 0
if exist "%~1\gmod.exe" set "gmod_dir=%~1"
exit /b 0
