@echo off
setlocal EnableDelayedExpansion
title Criar patch-Z.MPQ - WotLK HD Patch
cd /d "%~dp0"

rem ============================================================
rem  build-patch-Z.bat
rem  Cria o patch-Z.MPQ a partir das pastas do fork
rem  WotLK3.3.5_New_HD_Patch_2025 (Character, Creature,
rem  DBFilesClient, Item, Textures, World, etc.) usando o
rem  Ladik's MPQ Editor (MPQEditor.exe) em modo console.
rem
rem  Como usar:
rem    1. Coloque este .bat na raiz do fork (junto das pastas
rem       Character, Creature, DBFilesClient, Item, Textures, World).
rem    2. Deixe o MPQEditor.exe na mesma pasta (ou instalado).
rem    3. De dois cliques neste .bat.
rem    4. Copie o patch-Z.MPQ gerado para a pasta Data do WoW.
rem
rem  Opcional: arraste a pasta Data do WoW para cima deste .bat
rem  (ou passe o caminho como argumento) e ele copia sozinho,
rem  fazendo backup do patch-Z.MPQ antigo que estiver la.
rem ============================================================

set "OUT=patch-Z.MPQ"
set "SCRIPT=%~dp0build-patch-z.txt"

rem ---- Confere se esta na raiz do fork ----
if not exist "Textures" if not exist "Character" if not exist "DBFilesClient" (
    echo.
    echo [ERRO] Nao achei as pastas do patch aqui:
    echo        %CD%
    echo.
    echo Coloque este .bat na raiz do fork, na mesma pasta onde
    echo ficam Character, Creature, DBFilesClient, Item, Textures e World,
    echo e rode de novo.
    echo.
    pause
    exit /b 1
)

rem ---- Procura o MPQEditor.exe ----
set "MPQ="
if exist "%~dp0MPQEditor.exe" set "MPQ=%~dp0MPQEditor.exe"
if not defined MPQ if exist "%~dp0tools\MPQEditor.exe" set "MPQ=%~dp0tools\MPQEditor.exe"
if not defined MPQ for %%P in (
    "%ProgramFiles%\MPQ Editor\MPQEditor.exe"
    "%ProgramFiles(x86)%\MPQ Editor\MPQEditor.exe"
    "%ProgramFiles%\Ladik\MPQ Editor\MPQEditor.exe"
    "%ProgramFiles(x86)%\Ladik\MPQ Editor\MPQEditor.exe"
) do if not defined MPQ if exist %%P set "MPQ=%%~P"
if not defined MPQ (
    where MPQEditor.exe >nul 2>&1
    if not errorlevel 1 for /f "delims=" %%P in ('where MPQEditor.exe') do if not defined MPQ set "MPQ=%%P"
)
if not defined MPQ goto :noeditor

echo MPQEditor: %MPQ%
echo Pasta do patch: %CD%
echo.

rem ---- Backup do patch-Z.MPQ antigo, se existir ----
if exist "%OUT%" (
    echo Ja existe um %OUT% aqui. Movendo para %OUT%.bak ...
    move /y "%OUT%" "%OUT%.bak" >nul
    if errorlevel 1 (
        echo [ERRO] Nao consegui mover o %OUT% antigo. Feche o WoW e tente de novo.
        pause
        exit /b 1
    )
)

rem ---- Monta o script do MPQEditor ----
rem MaxFileCount 262144: o tamanho anterior era pouco e a pasta
rem World (ultima em ordem alfabetica) ficava de fora do MPQ.
> "%SCRIPT%" echo new "%OUT%" 262144
echo Tamanho do MPQ (MaxFileCount): 262144

if exist "World" (
    echo Pasta World: encontrada
) else (
    echo [AVISO] Pasta World NAO encontrada aqui. Baixe o fork
    echo         completo de novo, senao o patch fica sem World.
)

set /a FOLDERS=0
rem Pastas principais primeiro, World incluida explicitamente
for %%D in (Character Creature DBFilesClient Item Textures World) do (
    if exist "%%D" (
        echo Adicionando pasta: %%D
        >>"%SCRIPT%" echo add "%OUT%" "%%D" "%%D" /r /auto
        set /a FOLDERS+=1
    ) else (
        echo [AVISO] Pasta %%D nao encontrada, pulando.
    )
)
rem Qualquer outra pasta do fork
for /d %%D in (*) do (
    if /i not "%%D"==".git" if /i not "%%D"==".github" if /i not "%%D"=="tools" if /i not "%%D"=="Character" if /i not "%%D"=="Creature" if /i not "%%D"=="DBFilesClient" if /i not "%%D"=="Item" if /i not "%%D"=="Textures" if /i not "%%D"=="World" (
        echo Adicionando pasta: %%D
        >>"%SCRIPT%" echo add "%OUT%" "%%D" "%%D" /r /auto
        set /a FOLDERS+=1
    )
)

rem Verifica no script que World entrou mesmo
findstr /i /c:"World" "%SCRIPT%" >nul
if errorlevel 1 (
    echo [ERRO] A pasta World nao entrou no script do MPQ.
    pause
    exit /b 1
) else (
    echo Verificado: pasta World esta no script do MPQ.
)

if !FOLDERS!==0 (
    echo [ERRO] Nenhuma pasta do patch encontrada.
    pause
    exit /b 1
)

rem Arquivos-fonte que nao devem ir para dentro do MPQ
rem (os .csv sao a fonte dos .dbc; .md e documentacao).
for /r %%F in (*.csv *.md) do (
    set "REL=%%F"
    set "REL=!REL:~2!"
    >>"%SCRIPT%" echo delete "%OUT%" "!REL!"
)

>>"%SCRIPT%" echo flush "%OUT%"
>>"%SCRIPT%" echo close

echo.
echo Criando %OUT% ... isso pode demorar alguns minutos.
echo.
"%MPQ%" /console "%SCRIPT%"
set "RC=%ERRORLEVEL%"

if not exist "%OUT%" goto :fail
for %%A in ("%OUT%") do set "SIZE=%%~zA"
if "!SIZE!"=="0" goto :fail

echo.
echo ============================================================
echo  PRONTO! %OUT% criado com sucesso.
echo  Tamanho: !SIZE! bytes
echo  Arquivo: %CD%\%OUT%
echo ============================================================
echo.

rem ---- Copia para a pasta Data, se foi passada como argumento ----
if not "%~1"=="" (
    if exist "%~1" (
        if exist "%~1\%OUT%" (
            echo Fazendo backup do %OUT% que esta na pasta Data...
            copy /y "%~1\%OUT%" "%~1\%OUT%.bak" >nul
        )
        echo Copiando para "%~1" ...
        copy /y "%OUT%" "%~1\%OUT%" >nul
        if errorlevel 1 (
            echo [AVISO] Nao consegui copiar. Copie manualmente para a pasta Data.
        ) else (
            echo Copiado! Apague a pasta Cache do WoW antes de abrir o jogo.
        )
    ) else (
        echo [AVISO] Pasta "%~1" nao existe. Copie o %OUT% manualmente para a pasta Data.
    )
) else (
    echo Agora copie o %OUT% para a pasta Data do seu WoW 3.3.5,
    echo apague a pasta Cache e abra o jogo para testar.
)

echo.
pause
exit /b 0

:fail
echo.
echo [ERRO] O %OUT% nao foi criado (codigo !RC!).
echo O script usado ficou em: %SCRIPT%
echo Confira as mensagens do MPQEditor acima e tente de novo.
echo Se ja existia um %OUT%, ele foi guardado como %OUT%.bak
echo.
pause
exit /b 1

:noeditor
echo.
echo ============================================================
echo  MPQEditor.exe NAO encontrado.
echo ============================================================
echo.
echo Para criar o patch-Z.MPQ voce precisa do Ladik's MPQ Editor:
echo.
echo   1. Baixe o "MPQ Editor" do Ladik (gratis):
echo      http://www.zezula.net/en/mpq/download.html
echo   2. Extraia e coloque o MPQEditor.exe na MESMA pasta
echo      deste .bat (raiz do fork), ou instale normalmente.
echo   3. Rode este .bat de novo.
echo.
echo ---- Jeito manual (sem este .bat) ----
echo   1. Abra o MPQEditor.exe e clique em "New MPQ".
echo   2. Nome: patch-Z.MPQ  ^|  Max file count: 262144.
echo   3. Arraste as pastas Character, Creature, DBFilesClient,
echo      Item, Textures e World para dentro da janela do MPQEditor.
echo      (Nao coloque README, .csv nem a pasta .git.)
echo   4. Feche o MPQEditor para salvar.
echo   5. Copie o patch-Z.MPQ para a pasta Data do WoW,
echo      apague a pasta Cache e abra o jogo.
echo.
pause
exit /b 1
