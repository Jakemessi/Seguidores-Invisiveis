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
 echo =====================================================
 choice /C 01234 /N /M "Digite uma opcao [0-4]: "
 if errorlevel 255 goto :erro_menu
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

:compactar
 rem O ZIP usa a pasta de distribuicao, nao os arquivos de desenvolvimento.
 rem Verifica arquivos obrigatorios e recusa extras de desenvolvimento.
 rem Cria ZIP temporario antes de substituir um ZIP existente.
 powershell.exe -NoProfile -Command "$ErrorActionPreference='Stop'; $p=$env:PACKAGE; $z=$env:IAFT_ZIP; $required=@('fomod\info.xml','fomod\ModuleConfig.xml','fomod\photos\Babu.png','fomod\photos\Drake.jpg','fomod\photos\Furacao.jpg','fomod\photos\Invisibility affects followers too.png','fomod\photos\Yo soy watake.jpg','SkyPatcher\InvisibilityAffectsFollowersToo_Jakemessi.esp','SkyPatcher\Scripts\IAFT_InvisibilitySync.pex','SkyPatcher\SKSE\Plugins\SkyPatcher\ingestible\zz_InvisibilityAffectsFollowersToo\IAFT_Potion.ini.disabled','SkyPatcher\SKSE\Plugins\SkyPatcher\spell\zz_InvisibilityAffectsFollowersToo\IAFT_Spell.ini','InvisibilityAffectsFollowersToo.dll'); foreach($f in $required){if(-not (Test-Path -LiteralPath (Join-Path $p $f) -PathType Leaf)){throw ('Arquivo de distribuicao ausente: '+$f)}}; $bad=@(Get-ChildItem -LiteralPath $p -Recurse -Force | Where-Object {($_.PSIsContainer -and ($_.Name -eq '_PapyrusBuild' -or $_.FullName -eq (Join-Path $p 'SkyPatcher\Scripts\Source'))) -or (-not $_.PSIsContainer -and ($_.Extension -in '.bat','.ps1','.md','.psc','.pdb' -or $_.Name -eq 'PapyrusGamePath.txt'))}); if($bad.Count){$bad | ForEach-Object {Write-Host ('Arquivo de desenvolvimento: '+$_.FullName)}; throw 'Organize a pasta Nexus antes de compactar.'}; $dir=Split-Path -Parent $z; if(-not (Test-Path -LiteralPath $dir -PathType Container)){throw ('Pasta Downloads nao encontrada: '+$dir)}; $tmp=Join-Path $dir ('IAFT_'+[guid]::NewGuid().ToString('N')+'.zip'); try {Compress-Archive -Path (Join-Path $p '*') -DestinationPath $tmp -CompressionLevel Optimal -ErrorAction Stop; if(Test-Path -LiteralPath $z){[IO.File]::Replace($tmp,$z,$null)}else{[IO.File]::Move($tmp,$z)}; Write-Host ('ZIP criado: '+$z) -ForegroundColor Green} finally {if(Test-Path -LiteralPath $tmp){Remove-Item -LiteralPath $tmp -Force}}"
 exit /b %errorlevel%
