@echo off
setlocal EnableExtensions DisableDelayedExpansion
title GWater2 Installer

rem This script can be started from any folder. It never relies on the current
rem directory: all paths are absolute and temporary files are kept in %TEMP%

set "gw2_url=https://github.com/meetric1/gwater2/releases/download/v1.1/gwater2_1.1.zip"
rem Lua, materials, models and sounds. Keep the same version as the binary module
set "gw2_src=https://github.com/meetric1/gwater2/archive/refs/tags/v1.1.zip"
set "gw2_wsid=3403736992"
set "gmod_app=steamapps\common\GarrysMod"
set "gmod_dir="

set "powershell_version="
for /f "tokens=*" %%a in ('powershell -NoProfile -command $PSVersionTable.PSVersion.Major 2^>nul') do set "powershell_version=%%a"
if not defined powershell_version goto old_powershell
if %powershell_version% lss 4 goto old_powershell

call :find_gmod
if not defined gmod_dir (
  echo.
  echo GMod installation path not found. Please get gwater2 manually by downloading the .zip
  pause
  exit /b 1
)
set "addon_dir=%gmod_dir%\garrysmod\addons\gwater2"
set "workshop_dir=%gmod_dir%\..\..\workshop\content\4000\%gw2_wsid%"

:prompt
echo.
echo Detected Directory: "%gmod_dir%"
echo Make sure to close GMod before running the installer.
echo.
echo Select an option (Type 1 or 2 and hit enter):
echo 1) install
echo 2) uninstall
set "choice="
set /p "choice=> "
if not defined choice goto invalid
set "choice=%choice:"=%"
if "%choice%"=="1" goto install
if "%choice%"=="2" goto uninstall
:invalid
cls
echo Invalid option. Valid options are: 1, 2
goto prompt

:old_powershell
echo This script requires Windows PowerShell 4.0+ (included in Windows 8.1 and later)
pause
exit /b 1


rem ------------------------- INSTALL -------------------------=
:install
cls
set "gw2_tmp=%TEMP%\gwater2_install_%RANDOM%%RANDOM%"
mkdir "%gw2_tmp%"

rem The addon content is needed only when it is not already provided by
rem the workshop or by a source checkout. Two copies would conflict
set "gw2_content=1"
call :is_workshop
if not errorlevel 1 set "gw2_content="
call :is_source
if not errorlevel 1 set "gw2_content="

rem Download everything first, so a failure leaves the current install untouched
echo Downloading gwater2 binary module...
call :download "%gw2_url%" "module"
if errorlevel 1 goto install_failed
if defined gw2_content (
  echo Downloading gwater2 addon content...
  call :download "%gw2_src%" "source"
  if errorlevel 1 goto install_failed
)

echo Installing...
call :remove_addon
xcopy "%gw2_tmp%\module" "%gmod_dir%" /e /i /y /q
if errorlevel 1 (
  set "gw2_err=Copying failed. Is GMod still running?"
  goto install_failed
)
if not defined gw2_content goto install_done

rem The archive has a single root folder named after the version
set "src_dir="
pushd "%gw2_tmp%\source"
for /d %%D in (*) do set "src_dir=%gw2_tmp%\source\%%~D"
popd
for %%F in (lua materials models resource sound data_static) do (
  xcopy "%src_dir%\%%F" "%addon_dir%\%%F" /e /i /y /q
  if errorlevel 1 (
    set "gw2_err=Copying the addon content failed"
    goto install_failed
  )
)
if not exist "%addon_dir%\lua" (
  set "gw2_err=Copying the addon content failed"
  goto install_failed
)

:install_done
rmdir /s /q "%gw2_tmp%"

echo.
echo Finished Install
if defined gw2_content (
  echo Addon content installed in "%addon_dir%"
  echo If you subscribe to the workshop version later, run this installer again.
) else (
  echo Addon content was not downloaded, because it is already installed.
)
echo.
pause
exit /b 0

:install_failed
echo.
echo %gw2_err%
rmdir /s /q "%gw2_tmp%"
pause
exit /b 1


rem ------------------------- UNINSTALL -------------------------
:uninstall
cls
echo Uninstalling...
call :remove_addon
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
) do if exist "%gmod_dir%\%%~F" del "%gmod_dir%\%%~F"

echo.
echo Finished Uninstall
pause
exit /b 0


rem ------------------------- FUNCTIONS -------------------------

rem Download an archive and extract it in the temporary folder
rem   %1 - archive URL, %2 - name of the extracted folder
rem PowerShell reads the values from the environment, so no quoting is needed
:download
set "dl_url=%~1"
set "dl_zip=%gw2_tmp%\%~2.zip"
set "dl_dir=%gw2_tmp%\%~2"
set "gw2_err=Download failed"
powershell -NoProfile -command "$ErrorActionPreference='Stop'; $ProgressPreference='SilentlyContinue'; [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12; Invoke-WebRequest $env:dl_url -UseBasicParsing -OutFile $env:dl_zip"
if errorlevel 1 exit /b 1
if not exist "%dl_zip%" exit /b 1
set "gw2_err=Decompressing failed"
powershell -NoProfile -command "$ErrorActionPreference='Stop'; Add-Type -AssemblyName System.IO.Compression.FileSystem; [IO.Compression.ZipFile]::ExtractToDirectory($env:dl_zip, $env:dl_dir)"
if errorlevel 1 exit /b 1
exit /b 0

rem Succeeds when the workshop version is downloaded (the folder has files)
:is_workshop
if not exist "%workshop_dir%\" exit /b 1
set "workshop_file="
pushd "%workshop_dir%"
for %%A in (*) do set "workshop_file=%%~A"
popd
if defined workshop_file exit /b 0
exit /b 1

rem Succeeds when the addon folder is a source checkout
rem This script may be running from there (addons\gwater2\binary)
:is_source
if exist "%addon_dir%\.git" exit /b 0
if exist "%addon_dir%\binary\gwater2_install.bat" exit /b 0
exit /b 1

rem Remove a packaged copy of the addon, but never a source checkout
:remove_addon
if not exist "%addon_dir%\" exit /b 0
call :is_source
if errorlevel 1 (
  rmdir /s /q "%addon_dir%"
) else (
  echo Keeping the source files in "%addon_dir%"
)
exit /b 0

rem Find the GMod folder and store it in gmod_dir
:find_gmod
echo Searching for GMod via script location...
set "probe=%~dp0"
:find_parent
if "%probe:~-1%"=="\" set "probe=%probe:~0,-1%"
rem Stop when the drive root is reached
if "%probe:~2%"=="" goto find_registry
if exist "%probe%\gmod.exe" (
  echo [V] "%probe%"
  set "gmod_dir=%probe%"
  exit /b 0
)
for %%A in ("%probe%") do set "probe=%%~dpA"
goto find_parent

:find_registry
rem libraryfolders.vdf is UTF-8, so switch the code page for non-latin paths
set "code_page="
for /f "tokens=2 delims=:." %%A in ('chcp') do set "code_page=%%A"
chcp 65001 >nul

echo Searching for GMod via Steam libraries...
call :read_registry "HKCU\Software\Valve\Steam\ActiveProcess" "SteamClientDll"
call :read_registry "HKCU\Software\Valve\Steam" "SteamPath"
call :read_registry "HKLM\SOFTWARE\WOW6432Node\Valve\Steam" "InstallPath"
call :read_registry "HKLM\SOFTWARE\Valve\Steam" "InstallPath"

if defined code_page chcp %code_page% >nul
exit /b 0

rem Read the Steam folder from the registry and search its libraries
rem   %1 - registry key, %2 - value name
:read_registry
if defined gmod_dir exit /b 0
set "steam_dir="
for /f "tokens=1,2*" %%A in ('reg query "%~1" /v "%~2" 2^>nul') do if /i "%%A"=="%~2" set "steam_dir=%%C"
if not defined steam_dir exit /b 0
set "steam_dir=%steam_dir:/=\%"
rem SteamClientDll points to a file, so extract its folder
if /i "%steam_dir:~-4%"==".dll" for %%A in ("%steam_dir%") do set "steam_dir=%%~dpA"
if "%steam_dir:~-1%"=="\" set "steam_dir=%steam_dir:~0,-1%"
echo Steam path: "%steam_dir%"
call :check_library "%steam_dir%"
call :read_libraries "%steam_dir%\config\libraryfolders.vdf"
call :read_libraries "%steam_dir%\steamapps\libraryfolders.vdf"
exit /b 0

rem Check every "path" entry of a libraryfolders.vdf file
:read_libraries
if defined gmod_dir exit /b 0
if not exist "%~1" exit /b 0
for /f "usebackq tokens=1*" %%A in ("%~1") do if /i "%%~A"=="path" call :check_library "%%~B"
exit /b 0

rem Use the library when it contains the GMod executable
:check_library
if defined gmod_dir exit /b 0
set "library=%~1"
set "library=%library:\\=\%"
if "%library:~-1%"=="\" set "library=%library:~0,-1%"
if exist "%library%\%gmod_app%\gmod.exe" (
  echo [V] "%library%"
  set "gmod_dir=%library%\%gmod_app%"
) else (
  echo [X] "%library%"
)
exit /b 0
