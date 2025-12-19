@echo off
REM Универсальный скрипт проверки и установки Python для Windows
REM Версия: 2.0.0
REM Использование: install-python.bat [параметры]
REM   --mode, -m user    - Установка для текущего пользователя
REM   --mode, -m system  - Установка для всех пользователей (требует права администратора)
REM   --version, -v X.Y  - Указать версию Python (например: --version 3.11)
REM   --force, -f        - Принудительная установка, даже если Python другой версии уже установлен
REM   --interactive, -i  - Интерактивный режим выбора параметров
REM   --help, -h         - Показать справку
REM   Без параметров - Автоустановка (system если админ, иначе user)
REM Exit codes: 0 = Python готов к работе, 1 = Ошибка

chcp 65001 > nul

REM ===== НАСТРОЙКИ =====
REM Версия Python по умолчанию (рекомендуемая стабильная)
set "DEFAULT_PYTHON_VERSION=3.12"

REM Сохранение полного пути к скрипту ДО enabledelayedexpansion
set "SELF_PATH=%~f0"

setlocal enabledelayedexpansion

REM Проверка параметров
set "MODE="
set "AUTO_CONFIRM=1"
set "FORCE_INSTALL=0"
set "TARGET_VERSION="
set "INTERACTIVE_MODE=0"
set "ELEVATED_MODE=0"

REM Обработка всех параметров
:parse_args
if "%~1"=="" goto :args_done

set "ARG=%~1"

REM Справка --help, -h
if /i "%~1"=="--help" goto :show_help
if /i "%~1"=="-h" goto :show_help

REM Интерактивный режим --interactive, -i
if /i "%~1"=="--interactive" (
    set "INTERACTIVE_MODE=1"
    set "AUTO_CONFIRM=0"
    shift
    goto :parse_args
)
if /i "%~1"=="-i" (
    set "INTERACTIVE_MODE=1"
    set "AUTO_CONFIRM=0"
    shift
    goto :parse_args
)

REM Флаг --elevated (внутренний, для запуска с UAC)
if /i "%~1"=="--elevated" (
    set "ELEVATED_MODE=1"
    shift
    goto :parse_args
)

REM Поддержка формата --mode=value, -m=value
if /i "%ARG:~0,7%"=="--mode=" (
    set "MODE=%ARG:~7%"
    shift
    goto :parse_args
)
if /i "%ARG:~0,3%"=="-m=" (
    set "MODE=%ARG:~3%"
    shift
    goto :parse_args
)

REM Поддержка формата --mode value, -m value
if /i "%~1"=="--mode" (
    set "MODE=%~2"
    shift
    shift
    goto :parse_args
)
if /i "%~1"=="-m" (
    set "MODE=%~2"
    shift
    shift
    goto :parse_args
)

REM Ключ --force, -f
if /i "%~1"=="--force" (
    set "FORCE_INSTALL=1"
    shift
    goto :parse_args
)
if /i "%~1"=="-f" (
    set "FORCE_INSTALL=1"
    shift
    goto :parse_args
)

REM Ключ --version, -v с аргументом
if /i "%~1"=="--version" (
    set "TARGET_VERSION=%~2"
    shift
    shift
    goto :parse_args
)
if /i "%~1"=="-v" (
    set "TARGET_VERSION=%~2"
    shift
    shift
    goto :parse_args
)

REM Поддержка формата --version=value, -v=value
set "ARG_LEN=0"
call :strlen ARG_LEN ARG
if !ARG_LEN! geq 10 (
    if /i "!ARG:~0,10!"=="--version=" (
        set "TARGET_VERSION=!ARG:~10!"
        shift
        goto :parse_args
    )
)
if !ARG_LEN! geq 3 (
    if /i "!ARG:~0,3!"=="-v=" (
        set "TARGET_VERSION=!ARG:~3!"
        shift
        goto :parse_args
    )
)

shift
goto :parse_args

:show_help
echo Универсальный скрипт установки Python для Windows
echo.
echo Использование: install-python.bat [параметры]
echo.
echo Параметры:
echo   --mode, -m ^<user^|system^>  Режим установки:
echo                              user   - для текущего пользователя
echo                              system - для всех пользователей (требует админ)
echo   --version, -v ^<X.Y^>       Версия Python (3.11, 3.12, 3.13, 3.14)
echo   --force, -f               Принудительная установка указанной версии
echo   --interactive, -i         Интерактивный режим выбора параметров
echo   --help, -h                Показать эту справку
echo.
echo Без параметров: автоустановка Python %DEFAULT_PYTHON_VERSION%
echo   (system если запущен от админа, иначе user)
echo.
echo Примеры:
echo   install-python.bat                      Автоустановка
echo   install-python.bat -i                   Интерактивный режим
echo   install-python.bat -m user -v 3.11      Установить 3.11 для текущего пользователя
echo   install-python.bat --mode system -f     Принудительная установка для всех
exit /b 0

:args_done

REM Установка версии: указанная или по умолчанию
if "%TARGET_VERSION%"=="" set "TARGET_VERSION=%DEFAULT_PYTHON_VERSION%"

REM Настройка параметров в зависимости от режима
if /i "%MODE%"=="user" (
    set "INSTALL_TYPE=1"
)
if /i "%MODE%"=="system" (
    set "INSTALL_TYPE=2"
    set "INSTALL_FOR_ALL=1"
    set "NEED_ADMIN=1"
)

REM Если режим не указан и не интерактивный - автоопределение по правам
if "%MODE%"=="" if "%INTERACTIVE_MODE%"=="0" (
    net session >nul 2>&1
    if !errorlevel! equ 0 (
        REM Есть права администратора - установка для всех
        set "MODE=system"
        set "INSTALL_TYPE=2"
        set "INSTALL_FOR_ALL=1"
        set "NEED_ADMIN=1"
    ) else (
        REM Нет прав администратора - установка для текущего пользователя
        set "MODE=user"
        set "INSTALL_TYPE=1"
    )
)

REM [Шаг 1] Проверка Python в PATH
for /f "tokens=2 delims= " %%V in ('python --version 2^>nul') do set "INSTALLED_VERSION=%%V"
if defined INSTALLED_VERSION (
    REM Python найден, проверяем версию
    for /f "tokens=1,2 delims=." %%A in ("!INSTALLED_VERSION!") do set "INSTALLED_MAJOR=%%A.%%B"
    
    if "!FORCE_INSTALL!"=="1" (
        REM Режим --force: проверяем совпадение версии
        if "!INSTALLED_MAJOR!"=="!TARGET_VERSION!" (
            echo Python !INSTALLED_VERSION! уже установлен.
            exit /b 0
        ) else (
            echo Установлен Python !INSTALLED_VERSION!, требуется !TARGET_VERSION!. Продолжаем установку...
        )
    ) else (
        REM Обычный режим: любой Python подходит
        echo Python !INSTALLED_VERSION! уже установлен.
        exit /b 0
    )
)

REM [Шаг 2] Поиск Python в стандартных местах
set "PYTHON_FOUND=0"
set "PYTHON_PATH="

REM Проверка стандартных путей
set "SEARCH_PATHS=C:\Python312;C:\Python313;C:\Python314;C:\Python311;C:\Program Files\Python312;C:\Program Files\Python313;C:\Program Files\Python314;%LOCALAPPDATA%\Programs\Python\Python312;%LOCALAPPDATA%\Programs\Python\Python313;%LOCALAPPDATA%\Programs\Python\Python314;%LOCALAPPDATA%\Microsoft\WindowsApps\PythonSoftwareFoundation.Python.3.12_qbz5n2kfra8p0;%LOCALAPPDATA%\Microsoft\WindowsApps\PythonSoftwareFoundation.Python.3.13_qbz5n2kfra8p0"

for %%P in (%SEARCH_PATHS%) do (
    if exist "%%P\python.exe" (
        "%%P\python.exe" --version >nul 2>&1
        if errorlevel 1 (
            REM Ничего не делаем
        ) else (
            set "PYTHON_PATH=%%P"
            set "PYTHON_FOUND=1"
        )
    )
)

if "%PYTHON_FOUND%"=="1" (
    if "%AUTO_CONFIRM%"=="1" (
        set "ADD_TO_PATH=Y"
    ) else (
        set /p "ADD_TO_PATH=Добавить найденный Python в PATH? (Y/N): "
    )

    if /i "%ADD_TO_PATH%"=="Y" (
        REM Добавление в PATH для текущего пользователя через setx
        setx PATH "%PYTHON_PATH%;%PYTHON_PATH%\Scripts;%PATH%" >nul 2>&1

        REM Обновление PATH для текущей сессии
        set "PATH=%PYTHON_PATH%;%PYTHON_PATH%\Scripts;%PATH%"

        python --version >nul 2>&1

        if errorlevel 1 (
            REM Продолжаем установку
        ) else (
            exit /b 0
        )
    )
)

REM [Шаг 3] Выбор типа установки
if "%AUTO_CONFIRM%"=="0" (
    set "INSTALL_FOR_ALL=0"
    set "NEED_ADMIN=0"

    REM Интерактивный режим
    echo Python не установлен, выберите тип установки:
    echo ^[1^] Для текущего пользователя ^(рекомендуется^)
    echo ^[2^] Для всех пользователей
    set /p "INSTALL_TYPE=Ваш выбор (1 или 2, Enter = 1): "
)

REM По умолчанию - для текущего пользователя
if "%INSTALL_TYPE%"=="" set "INSTALL_TYPE=1"

if "%INSTALL_TYPE%"=="2" (
    set "INSTALL_FOR_ALL=1"
    set "NEED_ADMIN=1"
)

:admin_check
REM [Шаг 4] Проверка прав администратора (если нужно)
if "%NEED_ADMIN%"=="1" (
    net session >nul 2>&1
    if errorlevel 1 (
        echo Запрос прав администратора для установки...

        REM Перезапуск с правами администратора с параметрами
        set "ARGS=--mode system --elevated"
        if "!FORCE_INSTALL!"=="1" set "ARGS=!ARGS! --force"
        if not "!TARGET_VERSION!"=="" set "ARGS=!ARGS! --version !TARGET_VERSION!"
        
        REM Запуск с ожиданием результата
        powershell -NoProfile -Command "$p = Start-Process -FilePath '!SELF_PATH!' -ArgumentList '!ARGS!' -Verb RunAs -Wait -PassThru -ErrorAction SilentlyContinue; if ($p) { exit $p.ExitCode } else { exit 1 }"
        set "ADMIN_EXIT=!errorlevel!"
        
        if "!ADMIN_EXIT!"=="0" (
            echo.
            echo Установка завершена успешно.
            exit /b 0
        ) else (
            echo.
            echo Установка завершена с ошибкой ^(код: !ADMIN_EXIT!^)
            exit /b !ADMIN_EXIT!
        )
    )
)

REM [Шаг 5] Определение архитектуры системы
set "ARCH=x64"
if "%PROCESSOR_ARCHITECTURE%"=="AMD64" set "ARCH=x64"
if "%PROCESSOR_ARCHITECTURE%"=="x86" set "ARCH=x86"
if "%PROCESSOR_ARCHITECTURE%"=="ARM64" set "ARCH=arm64"

REM [Шаг 6] Определение версии Python для скачивания
REM Используем маппинг major -> full version для скачивания установщика
set "PYTHON_MAJOR=!TARGET_VERSION!"
set "PYTHON_VERSION="
if "!TARGET_VERSION!"=="3.12" set "PYTHON_VERSION=3.12.8"
if "!TARGET_VERSION!"=="3.11" set "PYTHON_VERSION=3.11.11"
if "!TARGET_VERSION!"=="3.13" set "PYTHON_VERSION=3.13.1"
if "!TARGET_VERSION!"=="3.14" set "PYTHON_VERSION=3.14.0a3"
if "!PYTHON_VERSION!"=="" (
    echo Неизвестная версия Python: !TARGET_VERSION!
    echo Поддерживаемые версии: 3.11, 3.12, 3.13, 3.14
    exit /b 1
)

REM [Шаг 8] Попытка установки через winget
winget --version >nul 2>&1
if %errorlevel% equ 0 (
    echo Установка Python, пожалуйста подождите...
    echo.

    if "!INSTALL_FOR_ALL!"=="1" (
        REM Для всех пользователей
        winget install Python.Python.!TARGET_VERSION! --scope machine --silent --accept-package-agreements --accept-source-agreements
    ) else (
        REM Для текущего пользователя
        winget install Python.Python.!TARGET_VERSION! --scope user --silent --accept-package-agreements --accept-source-agreements
    )

    if %errorlevel% equ 0 (
        echo
        echo ? Python установлен через winget
        goto :verify_installation
    )
)

REM Альтернативный метод: скачивание установщика
set "DOWNLOAD_URL="
if "%ARCH%"=="x64" set "DOWNLOAD_URL=https://www.python.org/ftp/python/%PYTHON_VERSION%/python-%PYTHON_VERSION%-amd64.exe"
if "%ARCH%"=="x86" set "DOWNLOAD_URL=https://www.python.org/ftp/python/%PYTHON_VERSION%/python-%PYTHON_VERSION%.exe"
if "%ARCH%"=="arm64" set "DOWNLOAD_URL=https://www.python.org/ftp/python/%PYTHON_VERSION%/python-%PYTHON_VERSION%-arm64.exe"

set "INSTALLER_PATH=%TEMP%\python-installer.exe"

echo Скачивание установщика, пожалуйста подождите...
echo.

powershell -Command "& {[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12; $ProgressPreference = 'SilentlyContinue'; try { Invoke-WebRequest -Uri '%DOWNLOAD_URL%' -OutFile '%INSTALLER_PATH%' -UseBasicParsing; exit 0 } catch { Write-Host 'Ошибка скачивания:' $_.Exception.Message; exit 1 }}"

if %errorlevel% neq 0 (
    echo ? Ошибка скачивания установщика
    echo Попробуйте установить Python вручную:
    echo   1. Перейдите на https://www.python.org/downloads/
    echo   2. Скачайте Python %PYTHON_VERSION% или новее
    echo   3. Запустите установщик с опцией "Add Python to PATH"
    exit /b 1
)

REM Установка Python
echo Установка Python, пожалуйста подождите...

if "!INSTALL_FOR_ALL!"=="1" (
    "%INSTALLER_PATH%" /quiet InstallAllUsers=1 PrependPath=1 Include_test=0 Include_launcher=1 SimpleInstall=1
) else (
    "%INSTALLER_PATH%" /quiet InstallAllUsers=0 PrependPath=1 Include_test=0 Include_launcher=1 SimpleInstall=1
)

if %errorlevel% neq 0 (
    echo ? Ошибка установки Python
    echo Код ошибки: %errorlevel%

    REM Попытка удаления частично установленного Python
    if exist "%INSTALLER_PATH%" (
        "%INSTALLER_PATH%" /uninstall /quiet
    )

    REM Удаление установщика
    del /f /q "%INSTALLER_PATH%" >nul 2>&1

    echo Рекомендуется установить Python вручную:
    echo   https://www.python.org/downloads/
    
    if "!ELEVATED_MODE!"=="1" (
        echo.
        echo Нажмите любую клавишу для закрытия...
        pause >nul
    )
    exit /b 1
)

echo ? Python установлен

REM Очистка
del /f /q "%INSTALLER_PATH%" >nul 2>&1

:verify_installation

REM [Шаг 9] Проверка установки и настройка PATH
REM Обновление PATH для текущей сессии
call :RefreshEnv

REM Небольшая задержка
timeout /t 2 /nobreak >nul

REM Проверка Python
python --version >nul 2>&1
if %errorlevel% neq 0 (
    REM Поиск Python снова с расширенными путями
    set "EXTENDED_PATHS=C:\Python312;C:\Python313;C:\Python314;C:\Program Files\Python312;C:\Program Files\Python313;C:\Program Files\Python314;%LOCALAPPDATA%\Programs\Python\Python312;%LOCALAPPDATA%\Programs\Python\Python313;%LOCALAPPDATA%\Programs\Python\Python314;%LOCALAPPDATA%\Microsoft\WindowsApps;%LOCALAPPDATA%\Microsoft\WindowsApps\PythonSoftwareFoundation.Python.3.12_qbz5n2kfra8p0;%LOCALAPPDATA%\Microsoft\WindowsApps\PythonSoftwareFoundation.Python.3.13_qbz5n2kfra8p0"

    for %%P in (!EXTENDED_PATHS!) do (
        if exist "%%P\python.exe" (
            "%%P\python.exe" --version >nul 2>&1
            if !errorlevel! equ 0 (
                set "PATH=%%P;%%P\Scripts;%PATH%"

                REM Проверка снова
                "%%P\python.exe" --version >nul 2>&1
                if !errorlevel! equ 0 (
                    goto :check_pip
                )
            )
        )
    )

    echo ? Не удалось найти Python после установки
    echo Попробуйте закрыть и открыть новую командную строку
    exit /b 1
)

:check_pip

REM Проверка pip
python -m pip --version >nul 2>&1
if %errorlevel% neq 0 (
    python -m ensurepip --upgrade >nul 2>&1
)

exit /b 0

REM ===== Функция обновления переменных окружения =====
:RefreshEnv
echo Обновление PATH в текущем сеансе...
REM Обновление PATH из реестра (системный и пользовательский)
for /f "tokens=2*" %%A in ('reg query "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Environment" /v PATH 2^>nul ^| findstr /i "PATH"') do set "SYS_PATH=%%B"
for /f "tokens=2*" %%A in ('reg query "HKCU\Environment" /v PATH 2^>nul ^| findstr /i "PATH"') do set "USER_PATH=%%B"

REM Объединяем системный и пользовательский PATH
if defined USER_PATH (
    set "PATH=%SYS_PATH%;%USER_PATH%"
) else (
    set "PATH=%SYS_PATH%"
)

REM Добавим стандартные пути Python явно (на случай задержки обновления PATH)
set "PATH=%PATH%;C:\Python312;C:\Python312\Scripts"
set "PATH=%PATH%;C:\Python313;C:\Python313\Scripts"
set "PATH=%PATH%;C:\Python314;C:\Python314\Scripts"
set "PATH=%PATH%;C:\Program Files\Python312;C:\Program Files\Python312\Scripts"
set "PATH=%PATH%;C:\Program Files\Python313;C:\Program Files\Python313\Scripts"
set "PATH=%PATH%;C:\Program Files\Python314;C:\Program Files\Python314\Scripts"
set "PATH=%PATH%;%LOCALAPPDATA%\Programs\Python\Python312;%LOCALAPPDATA%\Programs\Python\Python312\Scripts"
set "PATH=%PATH%;%LOCALAPPDATA%\Programs\Python\Python313;%LOCALAPPDATA%\Programs\Python\Python313\Scripts"
set "PATH=%PATH%;%LOCALAPPDATA%\Programs\Python\Python314;%LOCALAPPDATA%\Programs\Python\Python314\Scripts"
set "PATH=%PATH%;%LOCALAPPDATA%\Microsoft\WindowsApps"
set "PATH=%PATH%;%LOCALAPPDATA%\Microsoft\WindowsApps\PythonSoftwareFoundation.Python.3.12_qbz5n2kfra8p0"
set "PATH=%PATH%;%LOCALAPPDATA%\Microsoft\WindowsApps\PythonSoftwareFoundation.Python.3.13_qbz5n2kfra8p0"
set "PATH=%PATH%;%LOCALAPPDATA%\Microsoft\WindowsApps\PythonSoftwareFoundation.Python.3.14_qbz5n2kfra8p0"

echo PATH обновлён из реестра
exit /b 0

REM ===== Функция вычисления длины строки =====
:strlen <resultVar> <stringVar>
setlocal enabledelayedexpansion
set "s=!%~2!#"
set "len=0"
for %%P in (4096 2048 1024 512 256 128 64 32 16 8 4 2 1) do (
    if "!s:~%%P,1!" neq "" (
        set /a "len+=%%P"
        set "s=!s:~%%P!"
    )
)
endlocal & set "%~1=%len%"
exit /b 0
