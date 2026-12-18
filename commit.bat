@echo off
setlocal
rem Double-click this file to sync ANY git repo:
rem   git add -A  ->  git commit (message is just the commit time)  ->  git push
rem Repo independent: no hardcoded branch name, no hardcoded remote name, and it
rem still publishes commits a previous run left behind when the tree was clean.
rem No arguments, no typing needed.
rem
rem Keep this file ASCII-only: cmd.exe parses batch files by byte offset,
rem so multi-byte (UTF-8/GBK) text corrupts commands at random file sizes.

cd /d "%~dp0"

git rev-parse --git-dir >nul 2>&1
if errorlevel 1 (
    echo [FAIL] not a git repository: %CD%
    goto :end
)

rem Locale-independent timestamp, e.g. 2026-11-09 12:06:58
for /f "usebackq tokens=1,2" %%I in (`powershell -NoProfile -Command "Get-Date -Format 'yyyy-MM-dd HH:mm:ss'"`) do set "TS=%%I %%J"

git add -A
if errorlevel 1 (
    echo [FAIL] git add failed: check for a stray index.lock or file permissions.
    goto :end
)

echo === staged changes ===
git status --short

git diff --cached --quiet
if errorlevel 1 (
    git commit -m "%TS%"
    if errorlevel 1 (
        echo [FAIL] git commit failed: check user.name and user.email config.
        goto :end
    )
    echo [COMMIT] committed: %TS%
) else (
    echo [INFO] nothing new to commit.
)

:push
rem Ahead count against the upstream of the current branch; empty when unset
set "AHEAD="
for /f "usebackq delims=" %%I in (`git rev-list --count "@{u}..HEAD" 2^>nul`) do set "AHEAD=%%I"
if defined AHEAD goto :checkahead

set "REMOTENAME="
for /f "usebackq delims=" %%I in (`git remote`) do if not defined REMOTENAME set "REMOTENAME=%%I"
if not defined REMOTENAME goto :noremote

echo [PUSH] branch has no upstream yet, publishing it to remote %REMOTENAME%.
git push -u "%REMOTENAME%" HEAD
if errorlevel 1 goto :pushfail
echo [OK] all local commits are published.
goto :end

:checkahead
if "%AHEAD%"=="0" goto :clean
echo [PUSH] %AHEAD% local commit(s) not published yet.
git push
if errorlevel 1 goto :pushfail
echo [OK] all local commits are published.
goto :end

:noremote
echo [LOCAL] committed locally only: this repo has no remote configured.
goto :end

:clean
echo [CLEAN] nothing to commit and nothing to push.
goto :end

:pushfail
echo [FAIL] local commits are fine, but push failed. Run: git push

:end
pause
