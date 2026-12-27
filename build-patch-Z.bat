@echo off
setlocal EnableDelayedExpansion
title Create patch-Z.MPQ - WotLK HD Patch
cd /d "%~dp0"

rem ============================================================
rem  build-patch-Z.bat
rem  Creates patch-Z.MPQ from the folders of the
rem  WotLK3.3.5_New_HD_Patch_2025 fork (Character, Creature,
rem  DBFilesClient, Item, Textures, World, etc.) using
rem  Ladik's MPQ Editor (MPQEditor.exe) in console mode.
rem
rem  How to use:
rem    1. Put this .bat in the fork root (next to the Character,
rem       Creature, DBFilesClient, Item, Textures and World folders).
rem    2. Keep MPQEditor.exe in the same folder (or installed).
rem    3. Double-click this .bat.
rem    4. Copy the generated patch-Z.MPQ to your WoW Data folder.
rem
rem  Optional: drag your WoW Data folder onto this .bat
rem  (or pass its path as an argument) and it copies the file
rem  there for you, backing up any old patch-Z.MPQ found there.
rem ============================================================

set "OUT=patch-Z.MPQ"
set "SCRIPT=%~dp0build-patch-z.txt"
set "VERIFY=%~dp0verify-patch-z.txt"
set "LISTFILE=%~dp0patch-z-listfile.txt"

rem ---- Check that we are in the fork root ----
if not exist "Textures" if not exist "Character" if not exist "DBFilesClient" (
    echo.
    echo [ERROR] Could not find the patch folders here:
    echo        %CD%
    echo.
    echo Put this .bat in the fork root, in the same folder as
    echo Character, Creature, DBFilesClient, Item, Textures and World,
    echo then run it again.
    echo.
    pause
    exit /b 1
)

rem ---- Find MPQEditor.exe ----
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
echo Patch folder: %CD%
echo.

rem ---- Back up an existing patch-Z.MPQ, if any ----
if exist "%OUT%" (
    echo A %OUT% already exists here. Moving it to %OUT%.bak ...
    move /y "%OUT%" "%OUT%.bak" >nul
    if errorlevel 1 (
        echo [ERROR] Could not move the old %OUT%. Close WoW and try again.
        pause
        exit /b 1
    )
)

rem ---- Build the MPQEditor script ----
rem MaxFileCount 75536: the previous size was too small and the
rem World folder (last in alphabetical order) was left out of the MPQ.
> "%SCRIPT%" echo new "%OUT%" 75536
echo MPQ size (MaxFileCount): 75536

if exist "World" (
    echo World folder: found
) else (
    echo [WARNING] World folder NOT found here. Download the full
    echo           fork again, otherwise the patch will have no World.
)

set /a FOLDERS=0
rem Main folders first, World included explicitly
for %%D in (Character Creature DBFilesClient Item Textures World) do (
    if exist "%%D" (
        echo Adding folder: %%D
        >>"%SCRIPT%" echo add "%OUT%" "%%D" "%%D" /r /auto
        set /a FOLDERS+=1
    ) else (
        echo [WARNING] Folder %%D not found, skipping.
    )
)
rem Any other folder in the fork
for /d %%D in (*) do (
    if /i not "%%D"==".git" if /i not "%%D"==".github" if /i not "%%D"=="tools" if /i not "%%D"=="Character" if /i not "%%D"=="Creature" if /i not "%%D"=="DBFilesClient" if /i not "%%D"=="Item" if /i not "%%D"=="Textures" if /i not "%%D"=="World" (
        echo Adding folder: %%D
        >>"%SCRIPT%" echo add "%OUT%" "%%D" "%%D" /r /auto
        set /a FOLDERS+=1
    )
)

rem Verify in the script that World really got in
findstr /i /c:"World" "%SCRIPT%" >nul
if errorlevel 1 (
    echo [ERROR] The World folder did not get into the MPQ script.
    pause
    exit /b 1
) else (
    echo Verified: the World folder is in the MPQ script.
)

if !FOLDERS!==0 (
    echo [ERROR] No patch folders found.
    pause
    exit /b 1
)

rem Source files that must not go into the MPQ
rem (the .csv files are the source of the .dbc files; .md is documentation).
rem IMPORTANT: "for /r" returns the FULL disk path on Windows
rem (e.g. "C:\Users\...\DBFilesClient\CharSections.csv"), even as
rem "for /r ." - the leading ".\" form cannot be relied on. So strip
rem the fork-root prefix (%CD%\) by length to get the internal MPQ
rem name "DBFilesClient\CharSections.csv". Deleting by the full disk
rem path targets a name that does not exist inside the MPQ, and the
rem .csv files stay in the patch. That was the old bug.
set "ROOT=%CD%\"
rem (If the fork is at a drive root, %CD% already ends in a backslash:)
if "!ROOT:~-2!"=="\\" set "ROOT=!ROOT:~0,-1!"
rem Length of ROOT, used to strip it from full paths:
set "TMP=%ROOT%"
set /a ROOTLEN=0
:rootlen
if not defined TMP goto :rootlen_done
set "TMP=%TMP:~1%"
set /a ROOTLEN+=1
goto :rootlen
:rootlen_done
set /a DELETES=0
set "DELETE_ERROR="
pushd "%CD%"
for /r %%F in (*.csv *.md) do call :queue_delete "%%F"
popd
echo Source files queued for removal from the MPQ (.csv/.md): !DELETES!
if defined DELETE_ERROR (
    echo [ERROR] Could not build the internal MPQ name for a .csv/.md file.
    echo The script used was kept at: %SCRIPT%
    pause
    exit /b 1
)
if !DELETES!==0 echo [WARNING] No .csv/.md files found to remove.

>>"%SCRIPT%" echo flush "%OUT%"
>>"%SCRIPT%" echo close

echo.
echo Creating %OUT% ... this may take a few minutes.
echo.
"%MPQ%" /console "%SCRIPT%"
set "RC=%ERRORLEVEL%"

if not exist "%OUT%" goto :fail
for %%A in ("%OUT%") do set "SIZE=%%~zA"
if "!SIZE!"=="0" goto :fail

rem ---- Verify no .csv/.md stayed inside the MPQ ----
rem list syntax: list MpqFile [FileMask] [OutFile]
> "%VERIFY%" echo list "%OUT%" * "%LISTFILE%"
>>"%VERIFY%" echo close
if exist "%LISTFILE%" del "%LISTFILE%" >nul
"%MPQ%" /console "%VERIFY%" >nul
if exist "%LISTFILE%" (
    findstr /i /c:".csv" /c:".md" "%LISTFILE%" >nul
    if not errorlevel 1 (
        echo.
        echo [ERROR] .csv/.md files are STILL inside %OUT%:
        findstr /i /c:".csv" /c:".md" "%LISTFILE%"
        echo The MPQ was NOT copied anywhere. Script kept at: %SCRIPT%
        echo.
        pause
        exit /b 1
    )
    echo Verified: no .csv/.md files inside %OUT%.
) else (
    echo [WARNING] Could not list %OUT% to verify .csv/.md removal.
)

echo.
echo ============================================================
echo  DONE! %OUT% created successfully.
echo  Size: !SIZE! bytes
echo  File: %CD%\%OUT%
echo ============================================================
echo.

rem ---- Copy to the Data folder, if passed as an argument ----
if not "%~1"=="" (
    if exist "%~1" (
        if exist "%~1\%OUT%" (
            echo Backing up the %OUT% in the Data folder...
            copy /y "%~1\%OUT%" "%~1\%OUT%.bak" >nul
        )
        echo Copying to "%~1" ...
        copy /y "%OUT%" "%~1\%OUT%" >nul
        if errorlevel 1 (
            echo [WARNING] Could not copy. Copy it manually to the Data folder.
        ) else (
            echo Copied! Delete the WoW Cache folder before opening the game.
        )
    ) else (
        echo [WARNING] Folder "%~1" does not exist. Copy %OUT% manually to the Data folder.
    )
) else (
    echo Now copy %OUT% to the Data folder of your WoW 3.3.5,
    echo delete the Cache folder and open the game to test.
)

echo.
pause
exit /b 0

:queue_delete
rem %~1 is the full disk path, e.g.
rem "C:\Users\...\DBFilesClient\CharSections.csv" (a leading ".\"
rem relative form is also handled, just in case).
set "FULL=%~1"
if "!FULL:~0,2!"==".\" (
    set "REL=!FULL:~2!"
) else (
    rem Strip the fork-root prefix (%CD%\) by its length:
    call set "REL=%%FULL:~%ROOTLEN%%%"
)
if "!REL:~0,1!"=="\" set "REL=!REL:~1!"
rem Root files were never added (only folders are added), skip them:
rem a file inside an added folder always contains a backslash.
if "!REL!"=="!REL:\=!" exit /b 0
rem Folders that are never added to the MPQ:
if /i "!REL:~0,5!"==".git\" exit /b 0
if /i "!REL:~0,8!"==".github\" exit /b 0
if /i "!REL:~0,6!"=="tools\" exit /b 0
rem Safety: an internal MPQ name never contains a drive colon.
rem If it does, a full disk path leaked in and delete would miss.
if not "!REL!"=="!REL::=!" (
    echo [ERROR] Bad internal name for removal: !REL!
    set "DELETE_ERROR=1"
    exit /b 0
)
rem delete syntax: delete MpqFile FileName
>>"%SCRIPT%" echo delete "%OUT%" "!REL!"
set /a DELETES+=1
exit /b 0

:fail
echo.
echo [ERROR] %OUT% was not created (code !RC!).
echo The script used was kept at: %SCRIPT%
echo Check the MPQEditor messages above and try again.
echo If a %OUT% already existed, it was saved as %OUT%.bak
echo.
pause
exit /b 1

:noeditor
echo.
echo ============================================================
echo  MPQEditor.exe NOT found.
echo ============================================================
echo.
echo To create patch-Z.MPQ you need Ladik's MPQ Editor:
echo.
echo   1. Download Ladik's "MPQ Editor" (free):
echo      http://www.zezula.net/en/mpq/download.html
echo   2. Extract it and put MPQEditor.exe in the SAME folder
echo      as this .bat (the fork root), or install it normally.
echo   3. Run this .bat again.
echo.
echo ---- Manual way (without this .bat) ----
echo   1. Open MPQEditor.exe and click "New MPQ".
echo   2. Name: patch-Z.MPQ  ^|  Max file count: 75536.
echo   3. Drag the Character, Creature, DBFilesClient,
echo      Item, Textures and World folders into the MPQEditor window.
echo      (Do not add README, .csv files or the .git folder.)
echo   4. Close MPQEditor to save.
echo   5. Copy patch-Z.MPQ to your WoW Data folder,
echo      delete the Cache folder and open the game.
echo.
pause
exit /b 1
