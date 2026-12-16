@echo off
rem Builds rcutils' test_strdup and strdup_demo.exe for one variant of rcutils, in the environment
rem windows-env.bat sets up. Give the variant's directory, which holds the rcutils source in src\,
rem and this demo's directory:
rem   call build-variant.bat C:\w\before D:\a\rcutils\rcutils\.github\memchr_demo
rem Both programs go in the variant's build\, beside the rcutils.dll they load. Release, as the
rem ROS 2 binary release and users build.
setlocal
set "W=%~1"
cmake -S "%W%\src" -B "%W%\build" -G Ninja -DCMAKE_BUILD_TYPE=Release || exit /b 1
cmake --build "%W%\build" --target test_strdup || exit /b 1
cl /nologo /O2 /MD "%~2\strdup_demo.c" /I "%W%\src\include" /I "%W%\build\include" ^
  /Fo"%W%\build\strdup_demo.obj" /Fe"%W%\build\strdup_demo.exe" ^
  /link /LIBPATH:"%W%\build" rcutils.lib || exit /b 1
