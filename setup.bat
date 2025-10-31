@echo off
setlocal enabledelayedexpansion

echo.
echo 🚀 CSV Manager - Automated Setup ^& Launch
echo ==========================================
echo.

echo 📋 Checking requirements...
echo.

REM Check Node.js
where node >nul 2>nul
if %errorlevel% neq 0 (
    echo ❌ Node.js not found
    echo    Install from: https://nodejs.org ^(v18 or higher required^)
    exit /b 1
)
for /f "tokens=*" %%i in ('node -v') do set NODE_VERSION=%%i
echo ✅ Node.js %NODE_VERSION%

REM Check npm
where npm >nul 2>nul
if %errorlevel% neq 0 (
    echo ❌ npm not found
    exit /b 1
)
for /f "tokens=*" %%i in ('npm -v') do set NPM_VERSION=%%i
echo ✅ npm %NPM_VERSION%

REM Check Flutter
where flutter >nul 2>nul
if %errorlevel% neq 0 (
    echo ❌ Flutter not found
    echo    Install from: https://flutter.dev
    exit /b 1
)
for /f "tokens=2" %%i in ('flutter --version ^| findstr "Flutter"') do set FLUTTER_VERSION=%%i
echo ✅ Flutter %FLUTTER_VERSION%

echo.
echo 📦 Installing dependencies...
echo.

REM Backend installation
echo Installing backend dependencies...
cd backend
call npm install --silent
if %errorlevel% neq 0 (
    echo ❌ Failed to install backend dependencies
    exit /b 1
)
echo ✅ Backend dependencies installed

REM Frontend installation
echo.
echo Installing frontend dependencies...
cd ..\frontend
call flutter pub get >nul 2>&1
if %errorlevel% neq 0 (
    echo ❌ Failed to install frontend dependencies
    exit /b 1
)
echo ✅ Frontend dependencies installed

cd ..

echo.
echo 🎉 Setup completed successfully!
echo.
echo 🚀 Starting services...
echo.

REM Start backend
echo Starting backend...
cd backend
start /B cmd /c "npm run start:dev > ..\backend.log 2>&1"
cd ..
timeout /t 8 /nobreak >nul

echo ✅ Backend started

REM Start frontend
echo.
echo Starting frontend...
cd frontend
start /B cmd /c "flutter run -d chrome --web-port=8080 > ..\frontend.log 2>&1"
cd ..

echo.
echo ✅ Services are running!
echo.
echo ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
echo 📱 Frontend: http://localhost:8080
echo 🔧 Backend:  http://localhost:3000
echo ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
echo.
echo 💡 Logs:
echo    Backend: type backend.log
echo    Frontend: type frontend.log
echo.
echo Press Ctrl+C to stop services
echo.

pause

