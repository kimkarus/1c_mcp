@echo off
setlocal EnableExtensions DisableDelayedExpansion
chcp 65001 >nul
pushd "%~dp0" || exit /b 1
set "PYTHONUTF8=1"
set "PYTHONHOME="
set "PYTHONPATH="
set "PIP_DISABLE_PIP_VERSION_CHECK=1"
set "ROOT=%CD%"
set "REQ=%ROOT%\src\py_server\requirements.txt"
set "PY=venv\Scripts\python.exe"
if not exist "%REQ%" goto missing
if not exist "%ROOT%\src\py_server\__main__.py" goto missing
if exist "%PY%" goto check
echo Создаю окружение Python...
python -c "import sys; sys.exit(sys.version_info < (3,10))" >nul 2>&1
if errorlevel 1 goto launcher
python -m venv venv
if errorlevel 1 goto badpython
goto check
:launcher
py -3 -m venv venv
if errorlevel 1 goto badpython
:check
"%PY%" -c "import sys; print(sys.version); sys.exit(sys.version_info < (3,10) or sys.prefix == sys.base_prefix)"
if errorlevel 1 goto badpython
echo Проверяю зависимости...
"%PY%" -m pip install --no-input --retries 2 --timeout 15 -r "%REQ%"
if errorlevel 1 goto deps
set "PYTHONPATH=%ROOT%"
"%PY%" -c "from src.py_server.main import main; import uvicorn, fastapi, mcp"
if errorlevel 1 goto deps
if exist ".env" goto ready
if defined MCP_ONEC_URL goto ready
if defined MCP_TRANSPORT goto ready
if not exist "%ROOT%\src\py_server\env.example" goto missing
copy /-Y "%ROOT%\src\py_server\env.example" ".env" <nul >nul
if errorlevel 1 goto fail
echo Создан .env. Укажите URL базы, пользователя и пароль, затем повторите запуск.
goto fail
:ready
if /i "%~1"=="--check" goto success
echo Запуск 1С MCP. Остановка: Ctrl+C
"%PY%" -m src.py_server http --env-file "%ROOT%\.env"
if errorlevel 1 goto fail
:success
popd
exit /b 0
:missing
echo Не найдены файлы проекта в "%ROOT%". Поместите BAT рядом с папкой src.
goto fail
:badpython
echo Проверьте установку Python 3.10+ и окружение venv.
goto fail
:deps
echo Не удалось установить или загрузить зависимости. Проверьте вывод выше и доступ к PyPI.
:fail
popd
if /i not "%~1"=="--check" pause
exit /b 1
