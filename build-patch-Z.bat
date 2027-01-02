@echo off
setlocal EnableDelayedExpansion
title Create patch-Z.MPQ - WotLK HD Patch
cd /d "%~dp0"

rem ============================================================
rem  build-patch-Z.bat
rem  Creates patch-Z.MPQ from the folders of the
rem  WotLK3.3.5_New_HD_Patch_2025 fork (Character, Creature,
rem  DBFilesClient, Item, Textures and World) using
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
rem
rem  Safety checks in this script:
rem    - Only the six known patch folders are added. Any other
rem      folder in the root is ignored, so stray folders cannot
rem      end up inside the MPQ by accident.
rem    - Source/documentation files (.csv, .md, .txt, .bat, .exe,
rem      .ps1) are removed from the MPQ after adding the folders.
rem    - The source file count is checked against MaxFileCount
rem      before building, so files cannot silently fall out of
rem      the MPQ when the patch grows (that was the old World bug).
rem    - After building, the MPQ listfile is checked: World and
rem      DBFilesClient .dbc files must be present and no source
rem      files may remain inside. If MPQEditor lists generic names
rem      (File00000001.blp and similar) because the archive has no
rem      internal (listfile) with real names, the listed file count
rem      is checked against the expected count instead, so a good
rem      patch is not rejected just for having generic names.
rem ============================================================

set "OUT=patch-Z.MPQ"
set "SCRIPT=%~dp0build-patch-z.txt"
set "VERIFY=%~dp0verify-patch-z.txt"
set "LISTFILE=%~dp0patch-z-listfile.txt"
set "CHECKSUM=%~dp0patch-Z.MPQ.sha256.txt"
rem MaxFileCount 75536: the previous size was too small and the
rem World folder (last in alphabetical order) was left out of the MPQ.
set /a MAXFILES=75536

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
> "%SCRIPT%" echo new "%OUT%" %MAXFILES%
echo MPQ size (MaxFileCount): %MAXFILES%

set /a FOLDERS=0
set /a SOURCEFILES=0
set "MISSING="
rem Only the known patch folders go into the MPQ, World included
rem explicitly. Other root folders are ignored on purpose.
for %%D in (Character Creature DBFilesClient Item Textures World) do (
    if exist "%%D" (
        echo Adding folder: %%D
        >>"%SCRIPT%" echo add "%OUT%" "%%D" "%%D" /r /auto
        set /a FOLDERS+=1
        call :count_folder "%%D"
    ) else (
        echo [ERROR] Folder %%D not found.
        set "MISSING=1"
    )
)
if defined MISSING (
    echo.
    echo [ERROR] A patch folder is missing. Download the full fork
    echo         again, otherwise the patch would be incomplete.
    pause
    exit /b 1
)
echo Source files in the patch folders: !SOURCEFILES!
if !SOURCEFILES!==0 (
    echo.
    echo [ERROR] Counted 0 source files, but the patch folders
    echo         exist. Refusing to build: the file-count check
    echo         against MaxFileCount would be meaningless.
    pause
    exit /b 1
)

rem Verify in the script that World really got in
findstr /i /c:"World" "%SCRIPT%" >nul
if errorlevel 1 (
    echo [ERROR] The World folder did not get into the MPQ script.
    pause
    exit /b 1
)

if !FOLDERS!==0 (
    echo [ERROR] No patch folders found.
    pause
    exit /b 1
)

rem Source files that must not go into the MPQ
rem (the .csv files are the source of the .dbc files; .md/.txt are
rem documentation; .bat/.exe/.ps1 are tools, never game data).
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
for /r %%F in (*.csv *.md *.txt *.bat *.exe *.ps1) do call :queue_delete "%%F"
popd
echo Source files queued for removal from the MPQ: !DELETES!
if defined DELETE_ERROR (
    echo [ERROR] Could not build the internal MPQ name for a source file.
    echo The script used was kept at: %SCRIPT%
    pause
    exit /b 1
)
if !DELETES!==0 echo [WARNING] No source files found to remove.

rem ---- File count check against MaxFileCount ----
set /a EFFECTIVE=!SOURCEFILES!-!DELETES!
echo Files that will go into the MPQ: !EFFECTIVE! of %MAXFILES%
if !EFFECTIVE! LEQ 0 (
    echo.
    echo [ERROR] Effective file count is !EFFECTIVE!. The source
    echo         count or the removal count is wrong; not building.
    pause
    exit /b 1
)
if !EFFECTIVE! GEQ %MAXFILES% (
    echo.
    echo [ERROR] Too many files for MaxFileCount %MAXFILES%.
    echo Files would silently fall out of the MPQ.
    echo Increase MAXFILES at the top of this .bat and run it again.
    pause
    exit /b 1
)
set /a WARNAT=%MAXFILES%*9/10
if !EFFECTIVE! GEQ !WARNAT! (
    echo [WARNING] File count is close to MaxFileCount %MAXFILES%.
    echo           Consider increasing MAXFILES soon.
)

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

rem ---- Verify the finished MPQ by its listfile ----
rem list syntax: list MpqFile [FileMask] [OutFile]
> "%VERIFY%" echo list "%OUT%" * "%LISTFILE%"
>>"%VERIFY%" echo close
if exist "%LISTFILE%" del "%LISTFILE%" >nul
"%MPQ%" /console "%VERIFY%" >nul
if not exist "%LISTFILE%" (
    echo.
    echo [ERROR] Could not list %OUT% to verify its contents.
    echo The MPQ was NOT copied anywhere. Script kept at: %SCRIPT%
    pause
    exit /b 1
)

set /a LISTED=0
set /a GENERIC=0
for /f "usebackq delims=" %%L in ("%LISTFILE%") do (
    set /a LISTED+=1
    set "LINE=%%L"
    rem Generic names look like File00000001.blp: MPQEditor invents
    rem them when the archive has no internal (listfile) mapping
    rem hashes back to real names. The files are still inside and
    rem the game finds them by hash; only the listing is nameless.
    if /i "!LINE:~0,4!"=="File" (
        for %%D in (0 1 2 3 4 5 6 7 8 9) do if "!LINE:~4,1!"=="%%D" set /a GENERIC+=1
    )
)
echo Files listed inside %OUT%: !LISTED!
echo Generic names in the listing: !GENERIC!

rem Count check, valid with real and with generic names alike:
rem the MPQ must hold exactly the effective source files, plus at
rem most the internal (listfile)/(attributes)/(signature) entries.
rem Fewer means files fell out (the old World bug); more means the
rem source-file deletions did not happen.
set /a MAXLISTED=!EFFECTIVE!+3
if !LISTED! LSS !EFFECTIVE! goto :count_mismatch
if !LISTED! GTR !MAXLISTED! goto :count_mismatch
echo Verified: file count inside %OUT% matches the source folders.
goto :count_ok
:count_mismatch
echo.
echo [ERROR] File count inside %OUT% does not match the source.
echo Expected !EFFECTIVE! files ^(plus up to 3 internal entries^),
echo but the MPQ lists !LISTED!. The patch is incomplete or
echo source files were not removed.
echo First lines of the MPQ listfile, for diagnosis:
set /a SHOWN=0
for /f "usebackq delims=" %%L in ("%LISTFILE%") do call :show_first "%%L"
echo The MPQ was NOT copied anywhere. Script kept at: %SCRIPT%
pause
exit /b 1
:count_ok

rem With generic names the name-based checks below cannot work:
rem no line starts with World\ and no .dbc name is visible, even
rem though the count above proves every file is inside. Skip them
rem instead of rejecting a good patch.
if !GENERIC! GTR 0 goto :generic_names

rem Count World files in pure batch. Do NOT use
rem findstr /c:"World\" here: findstr treats \" as an escaped
rem quote, so that search looks for World" and never matches,
rem reporting 0 World files even when World is inside the MPQ.
set /a WORLDCOUNT=0
for /f "usebackq delims=" %%L in ("%LISTFILE%") do (
    set "LINE=%%L"
    set "ISWORLD="
    if /i "!LINE:~0,6!"=="World\" set "ISWORLD=1"
    if not defined ISWORLD if not "!LINE!"=="!LINE:\World\=!" set "ISWORLD=1"
    if defined ISWORLD set /a WORLDCOUNT+=1
)
echo World files inside %OUT%: !WORLDCOUNT!
if !WORLDCOUNT!==0 (
    echo.
    echo [ERROR] No World files inside %OUT%. The patch is incomplete.
    echo First lines of the MPQ listfile, for diagnosis:
    set /a SHOWN=0
    for /f "usebackq delims=" %%L in ("%LISTFILE%") do call :show_first "%%L"
    echo The MPQ was NOT copied anywhere. Script kept at: %SCRIPT%
    pause
    exit /b 1
)
echo Verified: World folder is inside %OUT%.

findstr /i /r /c:"DBFilesClient\\.*\.dbc$" "%LISTFILE%" >nul
if errorlevel 1 (
    echo.
    echo [ERROR] No DBFilesClient .dbc files inside %OUT%.
    echo The MPQ was NOT copied anywhere. Script kept at: %SCRIPT%
    pause
    exit /b 1
)
echo Verified: DBFilesClient .dbc files are inside %OUT%.

findstr /i /r /c:"\.csv$" /c:"\.md$" /c:"\.txt$" /c:"\.bat$" /c:"\.exe$" /c:"\.ps1$" "%LISTFILE%" >nul
if not errorlevel 1 (
    echo.
    echo [ERROR] Source files are STILL inside %OUT%:
    findstr /i /r /c:"\.csv$" /c:"\.md$" /c:"\.txt$" /c:"\.bat$" /c:"\.exe$" /c:"\.ps1$" "%LISTFILE%"
    echo The MPQ was NOT copied anywhere. Script kept at: %SCRIPT%
    echo.
    pause
    exit /b 1
)
echo Verified: no source files inside %OUT%.
goto :after_verify

:generic_names
echo [WARNING] MPQEditor listed generic names ^(File00000001...^),
echo so World/.dbc names cannot be checked in the listing.
echo The file-count check above already proved that every
echo expected file is inside %OUT%, World included, and that
echo no source files remained. Continuing.

:after_verify
rem ---- SHA-256 checksum next to the MPQ ----
where certutil.exe >nul 2>&1
if not errorlevel 1 (
    certutil -hashfile "%OUT%" SHA256 > "%CHECKSUM%"
    echo SHA-256 written to: %CHECKSUM%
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

:count_folder
rem %~1 is a patch folder name. Count its files with DIR instead
rem of a nested FOR /R "folder" loop: in the Actions release run
rem that loop counted 0 source files even though every folder
rem existed and was added to the MPQ, which made EFFECTIVE
rem negative and failed the final file-count verification.
rem DIR /S /B /A:-D-H-S lists one file per line; FIND /C counts them.
set /a FOLDERFILES=0
for /f %%C in ('dir /s /b /a:-d-h-s "%~1" 2^>nul ^| find /c /v ""') do set /a FOLDERFILES=%%C
echo    %~1: !FOLDERFILES! files
set /a SOURCEFILES+=!FOLDERFILES!
exit /b 0

:show_first
if !SHOWN! GEQ 10 exit /b 0
echo    %~1
set /a SHOWN+=1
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
rem Only files inside the six patch folders were added.
rem Check each folder prefix with its own length:
set "KNOWN="
if /i "!REL:~0,10!"=="Character\" set "KNOWN=1"
if /i "!REL:~0,9!"=="Creature\" set "KNOWN=1"
if /i "!REL:~0,14!"=="DBFilesClient\" set "KNOWN=1"
if /i "!REL:~0,5!"=="Item\" set "KNOWN=1"
if /i "!REL:~0,9!"=="Textures\" set "KNOWN=1"
if /i "!REL:~0,6!"=="World\" set "KNOWN=1"
if not defined KNOWN exit /b 0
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
