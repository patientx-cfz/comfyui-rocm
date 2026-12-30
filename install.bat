@echo off
setlocal enabledelayedexpansion

:: -------------------------------------------------------
:: LOGGING
:: Re-launches itself so all output goes to console + file.
:: Tries PowerShell Tee-Object first (live output + log).
:: Falls back to plain redirect if PowerShell is blocked
:: -------------------------------------------------------
if not defined _LOGGED (
    :: Generate safe log filename using PowerShell (avoids locale issues with %DATE%/%TIME%)
    for /f "usebackq delims=" %%D in (`powershell -NoProfile -Command "Get-Date -Format 'yyyy-MM-dd_HH-mm-ss'"`) do set "_TS=%%D"
    set "_LOGFILE=%~dp0install_log_!_TS!.txt"

    :: Try PowerShell tee (live console output + log file simultaneously)
    powershell -NoProfile -ExecutionPolicy Bypass -Command "exit 0" >nul 2>&1
    if errorlevel 1 (
        :: PowerShell unavailable or blocked - fall back to redirect-only logging
        echo [*] PowerShell unavailable - logging to file only ^(no live output^)
        echo [*] Log: !_LOGFILE!
        set "_LOGGED=1" && cmd /c "%~f0" %* > "!_LOGFILE!" 2>&1
    ) else (
        :: PowerShell available - tee to console and log file simultaneously
        echo.
        echo [*] Saving installation log to: !_LOGFILE!
        echo.
        powershell -NoProfile -ExecutionPolicy Bypass -Command "& { $env:_LOGGED='1'; & cmd /c '%~f0' %* 2>&1 | Tee-Object -FilePath '!_LOGFILE!' }"
    )
    exit /b
)

:: ANSI color support (Windows 10+)
for /f %%a in ('echo prompt $E ^| cmd') do set "ESC=%%a"
set "GREEN=%ESC%[32m"
set "YELLOW=%ESC%[33m"
set "RED=%ESC%[31m"
set "CYAN=%ESC%[36m"
set "BOLD=%ESC%[1m"
set "RESET=%ESC%[0m"

:: Parse --debug flag
set "DEBUG="
set "Q=>nul 2>&1"
set "QQ=--quiet"

for %%A in (%*) do (
    if /I "%%A"=="--debug" (
        set "DEBUG=1"
        set "Q="
        set "QQ=--verbose"
    )
)

:: In debug mode, show all commands; otherwise keep output clean
if defined DEBUG (
    echo %YELLOW%[DEBUG]%RESET% Debug mode enabled - full output will be shown
    echo.
) else (
    cls
)

title comfyui-rocm Installer

:: Keep the venv isolated from user-level site-packages that could shadow python_env's
set "PYTHONNOUSERSITE=1"

echo %CYAN%===================================================%RESET%
echo %CYAN%       comfyui-rocm - Automatic Installer%RESET%
echo %CYAN%  [AMD GCN5/Vega * RDNA1 * RDNA2 * RDNA3 * RDNA4]%RESET%
echo %CYAN%====================================================%RESET%
echo.

:: 1. Check if Python exists
if exist "python_env\python.exe" (
    echo %GREEN%[*]%RESET% Python environment found. Skipping download.
    goto :setup_environment
)

:: 2. Download Python Embeddable (for runtime)
echo %GREEN%[*]%RESET% [1/7] Downloading Python 3.12 Embeddable...
if not exist "python_env" mkdir "python_env"
curl -L --ssl-no-revoke "https://www.python.org/ftp/python/3.12.9/python-3.12.9-embed-amd64.zip" -o "python_embed.zip" --no-progress-meter %Q%
if errorlevel 1 (
    echo %RED%[!]%RESET% Error: Failed to download Python embeddable
    pause
    exit /b 1
)

:: 3. Download Python Full Installer (for dev files)
echo %GREEN%[*]%RESET% [2/7] Downloading Python development files...
curl -L --ssl-no-revoke https://www.python.org/ftp/python/3.12.9/python-3.12.9-amd64.zip -o python_full.zip --no-progress-meter %Q%
if errorlevel 1 (
    echo %RED%[!]%RESET% Error: Failed to download Python installer
    del "python_embed.zip" %Q%
    pause
    exit /b 1
)

:: 4. Extract embeddable Python
echo %GREEN%[*]%RESET% [3/7] Extracting Python runtime...
tar -xf "python_embed.zip" -C "python_env" %Q%
if errorlevel 1 (
    echo %RED%[!]%RESET% Error: Failed to extract Python
    pause
    exit /b 1
)
del "python_embed.zip"

:: 5. Install full Python to temp location to extract dev files
echo %GREEN%[*]%RESET% [4/7] Installing development components...
mkdir pythonfull
tar -xf "python_full.zip" -C "pythonfull" %Q%
:: Wait for installation
timeout /t 3 /nobreak %Q%

:: 6. Copy development files
echo %GREEN%[*]%RESET% [5/7] Copying headers and libraries...
if exist "pythonfull\include" (
    xcopy "pythonfull\include" "python_env\include\" /E /I /Q %Q%
    echo %GREEN%[*]%RESET% - Headers copied
) else (
    echo %YELLOW%[!]%RESET% Warning: Headers not found
)

if exist "pythonfull\libs" (
    xcopy "pythonfull\libs" "python_env\libs\" /E /I /Q %Q%
    echo %GREEN%[*]%RESET% - Libraries copied
) else (
    echo %YELLOW%[!]%RESET% Warning: Libs not found
)

:: Also copy the full Lib folder for completeness
if exist "\Lib" (
    xcopy "\Lib" "python_env\Lib\" /E /I /Q %Q%
    echo %GREEN%[*]%RESET% - Standard library copied
)

:: Clean up temp installation and installer
rd /s /q "pythonfull" %Q%
del "python_full.zip" %Q%

:: 7. Configure Python
echo %GREEN%[*]%RESET% [6/7] Configuring Python...
(
echo python312.zip
echo .
echo ..
echo import site
) > "python_env\python312._pth"

:: 8. Install Pip
echo %GREEN%[*]%RESET% [7/7] Installing Pip and build tools...
curl -L --ssl-no-revoke "https://bootstrap.pypa.io/get-pip.py" -o "get-pip.py" --no-progress-meter %Q%
if errorlevel 1 (
    echo %RED%[!]%RESET% Error: Failed to download get-pip.py
    pause
    exit /b 1
)
.\python_env\python.exe get-pip.py --no-warn-script-location %Q%
if errorlevel 1 (
    echo %RED%[!]%RESET% Error: Failed to install pip
    pause
    exit /b 1
)
del "get-pip.py"

:: Install build tools
.\python_env\python.exe -m pip install --upgrade pip setuptools==81 wheel --no-warn-script-location %Q%
.\python_env\python.exe -m pip install mpmath==1.3 --no-warn-script-location %Q%
if errorlevel 1 (
    echo %RED%[!]%RESET% Error: Failed to install build tools
    pause
    exit /b 1
)

:setup_environment
:: Set PATH for portable installation
set "PYTHON_DIR=%~dp0python_env"
set "PATH=%PYTHON_DIR%;%PYTHON_DIR%\Scripts;%PATH%"

:detect_gpu
echo.
echo %GREEN%[*]%RESET% Detecting GPU...

:: Check if detect_gpu.py exists
if not exist "detect_gpu.py" (
    echo %RED%[!]%RESET% Error: detect_gpu.py not found!
    pause
    exit /b 1
)

set "arch="
set "archs="
for /f "delims=" %%A in ('.\python_env\python.exe detect_gpu.py --all 2^>"%~dp0gpu_detect_debug.log"') do (
    if not "%%A"=="" (
        set "archs=%%A"
    )
)

:: The first architecture is the primary GPU
for /f "tokens=1" %%A in ("!archs!") do set "arch=%%A"

if "!arch!"=="" (
    echo %RED%[!]%RESET% GPU detection failed or unsupported GPU
    echo.
    type "%~dp0gpu_detect_debug.log" 2>nul
    pause
    exit /b 1
)

echo %GREEN%[*]%RESET% Detected GPU architecture: %CYAN%!arch!%RESET%

:: Install PyTorch based on detected GPU
:: Check if GPU uses legacy URL (gfx942 and gfx950 have working URLs but not in multi-arch yet)
set "USE_LEGACY_URL=0"
for %%G in (gfx942 gfx950) do (
    if /I "!arch!"=="%%G" set "USE_LEGACY_URL=1"
)

if !USE_LEGACY_URL!==1 (
    echo %YELLOW%[*]%RESET% Using legacy URL for %CYAN%!arch!%RESET% - Not available in multi-arch yet
    
    :: Map legacy GPU to its working URL
    if /I "!arch!"=="gfx942" (
        echo %GREEN%[*]%RESET% Installing ROCm for MI300/MI325 ^(gfx942^)...
        .\python_env\python.exe -m pip install rocm[devel,libraries] --index-url https://rocm.nightlies.amd.com/v2-staging/gfx942-dcgpu/ --no-warn-script-location %Q%
        if errorlevel 1 goto :install_failed
        .\python_env\scripts\rocm-sdk init %Q%
        if errorlevel 1 echo %YELLOW%[!]%RESET% Warning: rocm-sdk init failed, continuing anyway...
        echo %GREEN%[*]%RESET% Installing PyTorch for MI300/MI325 ^(gfx942^)...
        .\python_env\python.exe -m pip install --index-url https://rocm.nightlies.amd.com/v2-staging/gfx942-dcgpu/ torch torchaudio torchvision --no-warn-script-location %Q%
        if errorlevel 1 goto :install_failed
    )
    
    if /I "!arch!"=="gfx950" (
        echo %GREEN%[*]%RESET% Installing ROCm for MI350/MI355 ^(gfx950^)...
        .\python_env\python.exe -m pip install rocm[devel,libraries] --index-url https://rocm.nightlies.amd.com/v2-staging/gfx950-dcgpu/ --no-warn-script-location %Q%
        if errorlevel 1 goto :install_failed
        .\python_env\scripts\rocm-sdk init %Q%
        if errorlevel 1 echo %YELLOW%[!]%RESET% Warning: rocm-sdk init failed, continuing anyway...
        echo %GREEN%[*]%RESET% Installing PyTorch for MI350/MI355 ^(gfx950^)...
        .\python_env\python.exe -m pip install --index-url https://rocm.nightlies.amd.com/v2-staging/gfx950-dcgpu/ torch torchaudio torchvision --no-warn-script-location %Q%
        if errorlevel 1 goto :install_failed
    )
    
    goto :install_requirements
)

:: gfx1250, gfx110x, gfx115x have no working device-specific packages yet
:: on the new repo (or the old one) - not yet supported
set "UNSUPPORTED=0"
for %%G in (gfx1250 gfx110x gfx115x) do (
    if /I "!arch!"=="%%G" set "UNSUPPORTED=1"
)

if !UNSUPPORTED!==1 (
    echo %RED%[!]%RESET% Detected architecture %CYAN%!arch!%RESET% is not yet supported - no working PyTorch build available
    pause
    exit /b 1
)

:: All other GPUs use AMD's stable repo index
:: One device extra per architecture, so every discrete AMD GPU gets its kernels
set "DEVICE_EXTRAS="
for %%G in (!archs!) do (
    if defined DEVICE_EXTRAS (set "DEVICE_EXTRAS=!DEVICE_EXTRAS!,device-%%G") else (set "DEVICE_EXTRAS=device-%%G")
)

echo %GREEN%[*]%RESET% Using AMD stable repo for %CYAN%!archs!%RESET%
.\python_env\python.exe -m pip install "torch[!DEVICE_EXTRAS!]" "torchvision[!DEVICE_EXTRAS!]" torchaudio rocm-sdk-devel --pre --index-url https://stable.repo.amd.com/rocm/whl-next/ --no-warn-script-location %Q%
if errorlevel 1 goto :install_failed

echo %GREEN%[*]%RESET% Initializing rocm-sdk...
.\python_env\Scripts\rocm-sdk init %Q%
if errorlevel 1 echo %YELLOW%[!]%RESET% Warning: rocm-sdk init failed, continuing anyway...

goto :install_requirements

:install_requirements
set "IS_RDNA2=0"
if /I "!arch:~0,6!"=="gfx103" set "IS_RDNA2=1"

:: add gfx1011 & gfx1012 to rdna2 as well for custom comfy-kitchen
for %%G in (gfx1011 gfx1012) do if /I "!arch!"=="%%G" set "IS_RDNA2=1"

:: Fix: AMD moved rocm_kpack.dll from _rocm_sdk_devel to _rocm_sdk_core in some builds
if exist "python_env\Lib\site-packages\_rocm_sdk_core\bin\rocm_kpack.dll" (
    if not exist "python_env\Lib\site-packages\_rocm_sdk_devel\bin\rocm_kpack.dll" (
        if not exist "python_env\Lib\site-packages\_rocm_sdk_devel" (
            echo %YELLOW%[*]%RESET% _rocm_sdk_devel not expanded yet - retrying rocm-sdk init...
            .\python_env\Scripts\rocm-sdk init %Q%
        )
        echo %YELLOW%[*]%RESET% rocm_kpack.dll missing in _rocm_sdk_devel - copying from _rocm_sdk_core...
        copy "python_env\Lib\site-packages\_rocm_sdk_core\bin\rocm_kpack.dll" "python_env\Lib\site-packages\_rocm_sdk_devel\bin\rocm_kpack.dll" /y %Q%
    )
)

echo.
echo %GREEN%[*]%RESET% Installing comfyui-rocm...

:: Check if requirements.txt exists
if not exist "requirements.txt" (
    echo %RED%[!]%RESET% Error: requirements.txt not found!
    pause
    exit /b 1
)

.\python_env\python.exe -m pip install -r requirements.txt --no-warn-script-location %Q%
if errorlevel 1 goto :install_failed

:: RDNA2 gets the patientx/comfy-kitchen fork (HIP INT8) over the official build installed above
if "!IS_RDNA2!"=="1" (
    echo %GREEN%[*]%RESET% RDNA2 detected - installing comfy-kitchen fork with HIP INT8 support...
    .\python_env\python.exe install_kitchen_rdna2.py
    if errorlevel 1 echo %YELLOW%[!]%RESET% Warning: comfy-kitchen fork install failed, the official build stays. Run comfyui-rocm-updater.bat to retry.
)

echo %GREEN%[*]%RESET% Installing extensions...

cd custom_nodes
if not exist comfyui-manager git clone https://github.com/Comfy-Org/ComfyUI-Manager %QQ%
if not exist CFZ-SwitchMenu git clone https://github.com/patientx/CFZ-SwitchMenu.git %QQ%
if not exist CFZ-Caching git clone https://github.com/patientx/CFZ-Caching %QQ%
if not exist ComfyUI-HFRemoteVae git clone https://github.com/kijai/ComfyUI-HFRemoteVae %QQ%
if not "!IS_RDNA2!"=="1" if not exist ComfyUI-INT8-Fast-ROCM git clone https://github.com/patientx/ComfyUI-INT8-Fast-ROCM %QQ%
if not exist comfyui-h3-sla-attention-rocm git clone https://github.com/patientx/comfyui-h3-sla-attention-rocm %QQ%
cd ..
copy comfyui-rocm.bat comfyui-user.bat /y %Q%

:: diffusers install for hfremotevae
.\python_env\python.exe -m pip install diffusers %QQ%

echo %GREEN%[*]%RESET% Installing triton (v3.7.0.post26) ...
.\python_env\python.exe -m pip install triton-windows==3.7.0.post26 %QQ%
if errorlevel 1 goto :install_failed

if /I "!arch!"=="gfx1201" (
    echo %GREEN%[*]%RESET% Installing sage-attention native gfx1201 ...
    .\python_env\python.exe -m pip install --force-reinstall --no-deps "https://github.com/thehybrid1337/sageattention-rocm-gfx1201-win/releases/download/v2.2.0-rocm10.2-20260921/sageattention-2.2.0-cp312-cp312-win_amd64.whl" %QQ%
) else (
    echo %GREEN%[*]%RESET% Installing sage-attention ^(v2.2^) ...
    .\python_env\python.exe -m pip install --force-reinstall "https://github.com/patientx/sageattention-autotune/releases/download/qwen21fix/sageattention-2.2.0-py3-none-any.whl" %QQ%
)
if errorlevel 1 goto :install_failed

:: patches for sage-attention 1.06
:: echo %GREEN%[*]%RESET% Patching sage-attention...
:: del python_env\Lib\site-packages\sageattention\attn_qk_int8_per_block.py %Q%
:: curl -sL -o python_env\Lib\site-packages\sageattention\attn_qk_int8_per_block.py https://raw.githubusercontent.com/patientx/ComfyUI-Zluda/refs/heads/master/comfy/customzluda/sa/attn_qk_int8_per_block.py
:: del python_env\Lib\site-packages\sageattention\attn_qk_int8_per_block_causal.py %Q%
:: curl -sL -o python_env\Lib\site-packages\sageattention\attn_qk_int8_per_block_causal.py https://raw.githubusercontent.com/patientx/ComfyUI-Zluda/refs/heads/master/comfy/customzluda/sa/attn_qk_int8_per_block_causal.py
:: del python_env\Lib\site-packages\sageattention\quant_per_block.py %Q%
:: curl -sL -o python_env\Lib\site-packages\sageattention\quant_per_block.py https://raw.githubusercontent.com/patientx/ComfyUI-Zluda/refs/heads/master/comfy/customzluda/sa/quant_per_block.py

echo %GREEN%[*]%RESET% Installing bitsandbytes if available...

:: Install bitsandbytes
echo %GREEN%[*]%RESET% Installing bitsandbytes...
.\python_env\python.exe -m pip install https://github.com/0xDELUXA/bitsandbytes_win_rocm/releases/download/0.50.2.dev0-py3.12-rocm7.16-win_amd64_all/bitsandbytes-0.50.2.dev0-cp312-cp312-win_amd64.whl %QQ%
if errorlevel 1 goto :install_failed

:bnb_done

echo %GREEN%[*]%RESET% Installing flash-attention ^(aiter triton backend^)...
.\python_env\python.exe -m pip install https://github.com/0xDELUXA/flash-attention/releases/download/v2.8.4_win-rocm/flash_attn-2.8.4-py3-none-win_amd64.whl %QQ%
if errorlevel 1 (
    echo %YELLOW%[!]%RESET% Warning: flash-attention install failed, skipping...
    goto :fa_done
)
.\python_env\python.exe -m pip install https://github.com/0xDELUXA/flash-attention/releases/download/v2.8.4_win-rocm/amd_aiter-0.0.0-py3-none-win_amd64.whl %QQ%
if errorlevel 1 echo %YELLOW%[!]%RESET% Warning: aiter install failed, flash-attention will not work...

:fa_done

:verify_installation
echo.
echo %GREEN%[*]%RESET% Verifying installation...
echo.
echo %CYAN%------------------------------------------------------------%RESET%
echo %CYAN%  PYTORCH CONFIGURATION%RESET%
echo %CYAN%------------------------------------------------------------%RESET%

.\python_env\python.exe -c "import torch; print(f'  PyTorch Version: {torch.__version__}'); print(f'  ROCm Available: {torch.cuda.is_available()}'); print(f'  HIP Version: {torch.version.hip if torch.cuda.is_available() else \"N/A\"}'); print(f'  Device Count: {torch.cuda.device_count() if torch.cuda.is_available() else 0}'); print(f'  Device Name: {torch.cuda.get_device_name(0) if torch.cuda.is_available() else \"No ROCm device detected\"}')"

echo %RED%  GPU Architecture: !arch!%RESET%
echo %RED%  Status: Ready for use%RESET%
:install_complete

echo.
echo %GREEN%====================================================%RESET%
echo %GREEN%  Installation Complete!%RESET%
echo %GREEN%  Running comfyui-rocm-updater.bat once is recommended!%RESET%
echo %GREEN%  Run "comfyui-user.bat" to start comfyui-rocm%RESET%
echo %GREEN%====================================================%RESET%
goto :end

:install_failed
echo.
echo %RED%====================================================%RESET%
echo %RED%  Installation Failed!%RESET%
echo %RED%  Check the error messages above for details.%RESET%
echo %RED%====================================================%RESET%
goto :end

:end
pause
exit /b
