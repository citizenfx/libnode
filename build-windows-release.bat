@echo off
setlocal EnableExtensions EnableDelayedExpansion

rem Enter the Node source folder
pushd node

set "config_flags=%config_flags% --v8-disable-temporal-support"

rem Apply local patches, if any
for %%f in (../patches/*.patch) do (
    echo Applying %%f...
    git apply --reject --whitespace=fix "../patches/%%f"
)

rem Build Release and Debug DLLs (clang-cl, no tests, no npm)
call vcbuild.bat release x64 dll no-cctest clang-cl nonpm

rem Staging directories for packaging
set STAGE_ROOT=..\out
set STAGE_REL=%STAGE_ROOT%\Release
set STAGE_REL_LIB=%STAGE_REL%\lib

if not exist "%STAGE_REL%" mkdir "%STAGE_REL%"
if not exist "%STAGE_REL_LIB%" mkdir "%STAGE_REL_LIB%"

rem Helper to copy headers (*.h, *.hpp) recursively
rem Usage: call :copy_headers "src_dir" "dest_dir"
goto :after_functions
:copy_headers
    set SRC=%~1
    set DST=%~2
    if not exist "%DST%" mkdir "%DST%"
    rem robocopy returns codes <8 for success; ignore non-fatal codes
    robocopy "%SRC%" "%DST%" *.h   /S >nul & if errorlevel 8 exit /b %ERRORLEVEL%
    robocopy "%SRC%" "%DST%" *.hpp /S >nul & if errorlevel 8 exit /b %ERRORLEVEL%
    exit /b 0
:after_functions

echo Collect includes (node, uv, v8, openssl) into include/node
set INC_REL=%STAGE_REL%\include\node

call :copy_headers "src"               "%INC_REL%"   || goto :fail
call :copy_headers "deps\uv\include"  "%INC_REL%\uv\include"   || goto :fail
call :copy_headers "deps\v8\include"  "%INC_REL%\v8\include"   || goto :fail
call :copy_headers "deps\openssl"      "%INC_REL%\openssl"       || goto :fail

echo Locate built artifacts and copy/rename to expected names
echo %CWD%
set REL_BUILD=out\Release

copy /Y "%REL_BUILD%\libnode26.dll" "%STAGE_REL%\lib\libnode26.dll" >nul
copy /Y "%REL_BUILD%\libnode26.lib" "%STAGE_REL%\lib\libnode26.lib" >nul
copy /Y "%REL_BUILD%\libnode26.pdb" "%STAGE_REL%\lib\libnode26.pdb" >nul

popd
echo Windows Node build and packaging completed.
exit /b 0

:fail
popd
echo Build failed. See output above.
exit /b 1
