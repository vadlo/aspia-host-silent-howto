@echo off
setlocal

rem Build of the silent Aspia Host 2.7 MSI.
rem If aspia-host-config.json is next to this .bat, it is embedded into the MSI.
rem Otherwise a clean MSI is produced that reads aspia-host-config.json from the MSI folder.

set "WIX=C:\Users\Vadim\tools\wix"
set "ASPIA_VERSION=2.7.0"
set "ASPIA_BIN_DIR=%~dp0..\builds\ninja-multi-vcpkg-ci\Release"
set "OUT=%~dp0"
set "EXT=-ext WixUtilExtension"

cd /d "%~dp0"

if exist "aspia-host-config.json" (
    echo === EMBEDDED BUILD (config included) ===
    copy /Y "aspia-host-config.json" "%ASPIA_BIN_DIR%\aspia-host-config.json" >nul
    set "WXS=host-silent-embedded.wxs"
    set "MSI=aspia-host-2.7.0-silent-with-config.msi"
) else (
    echo === CLEAN BUILD (no config; place aspia-host-config.json next to MSI) ===
    set "WXS=host-silent.wxs"
    set "MSI=aspia-host-2.7.0-silent.msi"
)

echo === CANDLE ===
"%WIX%\candle.exe" -nologo -out "%ASPIA_BIN_DIR%\\" -arch x64 %EXT% "%WXS%"
if errorlevel 1 exit /b 1

echo === LIGHT ===
"%WIX%\light.exe" -nologo -out "%OUT%\%MSI%" %EXT% -cultures:en-us -loc translations\host.en-us.wxl "%ASPIA_BIN_DIR%\%WXS:.wxs=.wixobj%"
if errorlevel 1 exit /b 1

echo MSI_OK: %MSI%
