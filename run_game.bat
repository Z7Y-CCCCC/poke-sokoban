@echo off
setlocal
pushd "%~dp0" || exit /b 1
where godot >nul 2>&1
if errorlevel 1 (
    echo [ERROR] godot command not found in PATH. Please install Godot 4.8.
    pause
    popd
    exit /b 1
)
start "" godot --path "." %*
popd
endlocal
