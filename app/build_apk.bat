@echo off
title ZEPHYRA - building the Android app
cd /d "%~dp0"
set "PATH=C:\Users\loq\flutter\bin;%PATH%"
echo ==========================================================
echo   ZEPHYRA - building the Android app (APK)
echo   The first build can take 10-20 minutes. Keep this open.
echo ==========================================================
echo started %date% %time%> build_status.txt
if not exist "C:\Users\loq\Downloads\gradle-9.5.0-bin.zip" (
  echo  Could not find C:\Users\loq\Downloads\gradle-9.5.0-bin.zip
  echo  Check the file name in Downloads ^(it must be exactly gradle-9.5.0-bin.zip^) and tell Claude.
  echo FAILED - gradle zip missing> build_status.txt
  pause
  exit /b 1
)
for %%A in ("C:\Users\loq\Downloads\gradle-9.5.0-bin.zip") do echo zip size %%~zA bytes>> build_status.txt
powershell -NoProfile -ExecutionPolicy Bypass -Command "flutter pub get 2>&1 | Tee-Object -FilePath build_log.txt; if ($LASTEXITCODE -ne 0) { exit 1 }; flutter build apk --release 2>&1 | Tee-Object -FilePath build_log.txt -Append; exit $LASTEXITCODE"
if errorlevel 1 (
  echo FAILED>> build_status.txt
  echo.
  echo  BUILD FAILED. Tell Claude "build failed" - it can read the log.
  echo.
  pause
  exit /b 1
)
echo OK>> build_status.txt
echo.
echo  SUCCESS! Your app: build\app\outputs\flutter-apk\app-release.apk
echo  Tell Claude "done" and it will send the app to your phone.
echo.
explorer "build\app\outputs\flutter-apk"
pause
