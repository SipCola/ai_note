@echo off
setlocal DisableDelayedExpansion
chcp 65001 >nul
set "engine=%GODOT_EXE%"
if not exist "%engine%" set "engine=%~dp0godot.exe"
if not exist "%engine%" set "engine=%~dp0.godot\bin\godot.exe"
if not exist "%engine%" set "engine=%USERPROFILE%\Desktop\dsh\Godot\Godot_v4.7.2-stable_win64.exe"
if not exist "%engine%" for %%G in (godot4.exe) do set "engine=%%~$PATH:G"
if not exist "%engine%" for %%G in (godot.exe) do set "engine=%%~$PATH:G"
if not exist "%engine%" goto web
start "" "%engine%" --path "%~dp0."
if errorlevel 1 (
    echo 无法启动 Godot，请检查 "%engine%"。
    goto failed
)
exit /b 0

:web
for %%F in (index.html index.js index.pck.gz index.wasm.gz) do if not exist "%~dp0web\%%F" goto missing
where.exe python.exe >nul 2>&1 || goto missing
pushd "%~dp0web" || goto failed
echo 未找到 Godot，正在通过本机端口 18747 启动网页版。存档与桌面版独立，游戏期间请保留此窗口。
python.exe -I -c "import os, http.server as h; server=h.ThreadingHTTPServer(('127.0.0.1', 18747), h.SimpleHTTPRequestHandler); os.startfile('http://127.0.0.1:18747/'); server.serve_forever()"
popd
if errorlevel 1 goto failed
exit /b 0

:failed
pause
exit /b 1

:missing
echo 找不到 Godot 4，请将 godot.exe 放在项目目录，或设置 GODOT_EXE 环境变量。
pause
exit /b 1
