@echo off
setlocal
pushd "%~dp0.." || exit /b 1
where cl >nul 2>&1 || (
    echo Please run this script in an x64 Native Tools Command Prompt for Visual Studio.
    popd
    exit /b 1
)
if not exist build mkdir build
for %%n in (light probes lake_light) do (
    cl /nologo /std:c++17 /DNOMINMAX /O2 /fp:fast /LD /EHsc tools\%%n.cpp /Fo:build\%%n.obj /Fe:build\%%n.dll /link /IMPLIB:build\%%n.lib
    if errorlevel 1 (
        popd
        exit /b 1
    )
)
popd
exit /b 0
