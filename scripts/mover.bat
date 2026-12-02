@echo off
setlocal EnableExtensions DisableDelayedExpansion
rem IAFT - menu de desenvolvimento e publicacao.
rem Este arquivo deve ficar na pasta scripts do repositorio.
for %%I in ("%~dp0..") do set "ROOT=%%~fI"
set "PACKAGE=%ROOT%\Nexus\Invisibility affects followers too"
set "SRC=%PACKAGE%\SkyPatcher"
set "PSC=%~dp0Papyrus\Source\IAFT_InvisibilitySync.psc"
set "COMPILER=%~dp0Papyrus\Compilar_Papyrus_IAFT.ps1"
set "DST=C:\Modding\MO2\mods\CORINTHIANS"
set "ESP=InvisibilityAffectsFollowersToo_Jakemessi.esp"
set "DLL=InvisibilityAffectsFollowersToo.dll"
set "IAFT_ZIP=H:\Bibliotecas\Downloads\Invisibility affects followers too.zip"

rem Compatibilidade com chamadas antigas via terminal.
if /I "%~1"=="/esp-only" goto :direto_esp

:menu
 echo.
 echo =====================================================
 echo        IAFT - Invisibility Affects Followers Too
 echo =====================================================
 echo  0 - Sair
 echo  1 - Atualizar mod no MO2 (ESP, Papyrus e DLL)
 echo  2 - Compilar Papyrus
 echo  3 - Compactar para publicacao no Nexus
 echo  4 - Atualizar somente ESP + Papyrus + SkyPatcher
 echo  5 - Compilar DLL (C++ - Release Incremental)
 echo  6 - Recompilar DLL (C++ - Clean Release)
 echo  7 - Compilar DLL e compactar para o Nexus
 echo =====================================================
 choice /C 01234567 /N /M "Digite uma opcao [0-7]: "
 if errorlevel 255 goto :erro_menu
 if errorlevel 8 goto :op_build_zip
 if errorlevel 7 goto :op_build_clean
 if errorlevel 6 goto :op_build
 if errorlevel 5 goto :op_esp
 if errorlevel 4 goto :op_zip
 if errorlevel 3 goto :op_compile
 if errorlevel 2 goto :op_move
 if errorlevel 1 goto :sair
 goto :sair

:op_move
 call :atualizar 0
 goto :resultado
:op_compile
 call :compilar
 goto :resultado
:op_zip
 call :compactar
 goto :resultado
:op_esp
 call :atualizar 1
 goto :resultado
:op_build
 call :compilar_dll
 goto :resultado
:op_build_clean
 call :compilar_dll clean
 goto :resultado
:op_build_zip
 call :compilar_e_compactar
 goto :resultado
:resultado
 if errorlevel 1 (
     echo [ERRO] Operacao nao concluida. Confira as mensagens acima.
 ) else (
     echo [OK] Operacao concluida.
 )
 goto :menu
:erro_menu
 echo [ERRO] Falha ao ler o menu.
 exit /b 1
:sair
 exit /b 0
:direto_esp
 call :atualizar 1
 exit /b %errorlevel%

:atualizar
 rem Validar antes de copiar. Nao alterar meta.ini nem apagar arquivos.
 if not exist "%DST%\" (
     echo [ERRO] Pasta do mod nao encontrada: "%DST%"
     exit /b 1
 )
 for %%F in ("%SRC%\%ESP%" "%SRC%\Scripts\IAFT_InvisibilitySync.pex" "%PSC%" "%SRC%\SKSE\Plugins\SkyPatcher\spell\zz_InvisibilityAffectsFollowersToo\IAFT_Spell.ini") do (
     if not exist "%%~fF" (
         echo [ERRO] Arquivo nao encontrado: "%%~fF"
         exit /b 1
     )
 )
 if "%~1"=="0" if not exist "%ROOT%\SKSE\%DLL%" (
     echo [ERRO] DLL compilada nao encontrada em "%ROOT%\SKSE".
     echo Compile o C++ ou use a opcao 4 para atualizar sem DLL.
     exit /b 1
 )
 echo.
 echo Atualizando "%DST%"...
 copy /Y "%SRC%\%ESP%" "%DST%\%ESP%" >nul
 if errorlevel 1 exit /b 1
 echo [OK] ESP
 if not exist "%DST%\Scripts\Source\" mkdir "%DST%\Scripts\Source"
 if not exist "%DST%\Scripts\Source\" exit /b 1
 copy /Y "%SRC%\Scripts\IAFT_InvisibilitySync.pex" "%DST%\Scripts\IAFT_InvisibilitySync.pex" >nul
 if errorlevel 1 exit /b 1
 copy /Y "%PSC%" "%DST%\Scripts\Source\IAFT_InvisibilitySync.psc" >nul
 if errorlevel 1 exit /b 1
 echo [OK] PEX e PSC
 robocopy "%SRC%\SKSE\Plugins\SkyPatcher" "%DST%\SKSE\Plugins\SkyPatcher" *.ini /S /IS /IT /R:1 /W:1 /NFL /NDL /NJH /NJS /NP >nul
 if errorlevel 8 exit /b 1
 echo [OK] Configuracoes SkyPatcher
 if "%~1"=="1" (
     echo [INFO] DLL instalada preservada. Esta opcao nao a desativa.
     exit /b 0
 )
 if not exist "%ROOT%\SKSE\%DLL%" (
     echo [AVISO] DLL compilada nao encontrada em "%ROOT%\SKSE".
     echo [AVISO] DLL instalada preservada. Compile o C++ para atualiza-la.
     exit /b 1
 )
 if not exist "%DST%\SKSE\Plugins\" mkdir "%DST%\SKSE\Plugins"
 copy /Y "%ROOT%\SKSE\%DLL%" "%DST%\SKSE\Plugins\%DLL%" >nul
 if errorlevel 1 exit /b 1
 echo [OK] DLL
 exit /b 0

:compilar
 if not exist "%COMPILER%" (
     echo [ERRO] Compilador nao encontrado: "%COMPILER%"
     echo Verifique se a reorganizacao da pasta Nexus foi realizada.
     exit /b 1
 )
 powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%COMPILER%" -ExtraSourcePath "C:\Modding\MO2\mods\Scripts\Source\Scripts"
 exit /b %errorlevel%

:compilar_dll
 setlocal EnableExtensions DisableDelayedExpansion
 rem Executar a build a partir da raiz, mesmo com o BAT dentro de scripts.
 pushd "%ROOT%" || (endlocal & exit /b 1)
 set "CMAKE="
 where cmake >nul 2>&1
 if not errorlevel 1 set "CMAKE=cmake"
 if not defined CMAKE if exist "C:\Programas\CMake\bin\cmake.exe" set "CMAKE=C:\Programas\CMake\bin\cmake.exe"
 if not defined CMAKE if exist "C:\Program Files\CMake\bin\cmake.exe" set "CMAKE=C:\Program Files\CMake\bin\cmake.exe"
 if not defined CMAKE (
     echo [ERRO] CMake nao encontrado.
     goto :build_erro
 )
 if not exist "build\release\CMakeCache.txt" (
     echo [ERRO] Configuracao CMake nao encontrada em build\release.
     echo Configure o projeto antes de compilar.
     goto :build_erro
 )
 rem Preparar o MSVC x64 quando o BAT e executado em um terminal comum.
 where cl >nul 2>&1
 if errorlevel 1 (
     if exist "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\Common7\Tools\VsDevCmd.bat" (
         call "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\Common7\Tools\VsDevCmd.bat" -arch=x64 -host_arch=x64
         if errorlevel 1 goto :build_erro
     ) else if exist "C:\Program Files\Microsoft Visual Studio\2022\Community\Common7\Tools\VsDevCmd.bat" (
         call "C:\Program Files\Microsoft Visual Studio\2022\Community\Common7\Tools\VsDevCmd.bat" -arch=x64 -host_arch=x64
         if errorlevel 1 goto :build_erro
     )
 )
 where cl >nul 2>&1
 if errorlevel 1 (
     echo [ERRO] Compilador MSVC nao encontrado.
     goto :build_erro
 )
 rem VsDevCmd pode alterar o diretorio atual.
 cd /d "%ROOT%" || goto :build_erro
 if /I "%~1"=="clean" (
     echo.
     echo Limpando build Release para recompilar todo o projeto...
     "%CMAKE%" --build "build\release" --config Release --target clean
     if errorlevel 1 goto :build_erro
 )
 echo.
 echo Compilando InvisibilityAffectsFollowersToo - Release...
 echo.
 "%CMAKE%" --build "build\release" --config Release --parallel 4
 if errorlevel 1 goto :build_erro
 echo.
 echo ==========================================
 echo  BUILD CONCLUIDA COM SUCESSO!
 echo ==========================================
 popd
 endlocal & exit /b 0

:build_erro
 echo Build nao concluida.
 popd
 endlocal & exit /b 1

:compilar_e_compactar
 rem Usar a build incremental e interromper se qualquer etapa falhar.
 call :compilar_dll
 if errorlevel 1 exit /b 1
 rem Copiar a DLL original da build Release, mesmo quando Ninja nao recompila.
 if not exist "%ROOT%\build\release\%DLL%" (
     echo [ERRO] DLL Release nao encontrada em "%ROOT%\build\release".
     exit /b 1
 )
 if not exist "%PACKAGE%\" (
     echo [ERRO] Pasta de distribuicao nao encontrada: "%PACKAGE%"
     exit /b 1
 )
 copy /Y "%ROOT%\build\release\%DLL%" "%PACKAGE%\%DLL%" >nul
 if errorlevel 1 exit /b 1
 echo [OK] DLL Release atualizada no pacote Nexus.
 call :compactar
 exit /b %errorlevel%

:compactar
 rem O ZIP usa a pasta de distribuicao, nao os arquivos de desenvolvimento.
 rem Verifica arquivos obrigatorios e recusa extras de desenvolvimento.
 rem Cria ZIP temporario antes de substituir um ZIP existente.
 powershell.exe -NoProfile -Command "$ErrorActionPreference='Stop'; $p=$env:PACKAGE; $z=$env:IAFT_ZIP; $required=@('fomod\info.xml','fomod\ModuleConfig.xml','fomod\photos\Babu.png','fomod\photos\Drake.jpg','fomod\photos\Furacao.jpg','fomod\photos\Invisibility affects followers too.png','fomod\photos\Yo soy watake.jpg','SkyPatcher\InvisibilityAffectsFollowersToo_Jakemessi.esp','SkyPatcher\Scripts\IAFT_InvisibilitySync.pex','SkyPatcher\SKSE\Plugins\SkyPatcher\ingestible\zz_InvisibilityAffectsFollowersToo\IAFT_Potion.ini.disabled','SkyPatcher\SKSE\Plugins\SkyPatcher\spell\zz_InvisibilityAffectsFollowersToo\IAFT_Spell.ini','InvisibilityAffectsFollowersToo.dll'); foreach($f in $required){if(-not (Test-Path -LiteralPath (Join-Path $p $f) -PathType Leaf)){throw ('Arquivo de distribuicao ausente: '+$f)}}; $bad=@(Get-ChildItem -LiteralPath $p -Recurse -Force | Where-Object {($_.PSIsContainer -and ($_.Name -eq '_PapyrusBuild' -or $_.FullName -eq (Join-Path $p 'SkyPatcher\Scripts\Source'))) -or (-not $_.PSIsContainer -and ($_.Extension -in '.bat','.ps1','.md','.psc','.pdb' -or $_.Name -eq 'PapyrusGamePath.txt'))}); if($bad.Count){$bad | ForEach-Object {Write-Host ('Arquivo de desenvolvimento: '+$_.FullName)}; throw 'Organize a pasta Nexus antes de compactar.'}; $dir=Split-Path -Parent $z; if(-not (Test-Path -LiteralPath $dir -PathType Container)){throw ('Pasta Downloads nao encontrada: '+$dir)}; $tmp=Join-Path $dir ('IAFT_'+[guid]::NewGuid().ToString('N')+'.zip'); try {Compress-Archive -Path (Join-Path $p '*') -DestinationPath $tmp -CompressionLevel Optimal -ErrorAction Stop; if(Test-Path -LiteralPath $z){[IO.File]::Replace($tmp,$z,$null)}else{[IO.File]::Move($tmp,$z)}; Write-Host ('ZIP criado: '+$z) -ForegroundColor Green} finally {if(Test-Path -LiteralPath $tmp){Remove-Item -LiteralPath $tmp -Force}}"
 exit /b %errorlevel%
