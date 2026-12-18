::@echo off
SETLOCAL
SET "SCRIPT_DIR=%~dp0"

SET "START_DIR=%1%"
SET "BUILD_TYPE=%2%"
echo %START_DIR%

IF "%~1" == "" GOTO NoPath
IF "%~2" == "" GOTO NoBuildType

SET NUM_THREADS=4
SET "CMAKE_BUILD_TYPE=%BUILD_TYPE%"
SET "CMAKE_BUILD_SETTINGS=-DCMAKE_BUILD_TYPE=%CMAKE_BUILD_TYPE%"
SET "CMAKE_CONFIG_SETTINGS=--config %CMAKE_BUILD_TYPE%"
:: Build settigs
SET BUILD_OGRE=true
SET BUILD_BULLET=true
SET BUILD_SQUIRREL=true
SET BUILD_ENTITYX=true
SET BUILD_COLIBRI=true
SET BUILD_DETOUR=true
SET BUILD_SDL2=true
SET BUILD_SDL3=true
SET BUILD_OPENALSOFT=true
SET BUILD_NFD=true
SET BUILD_LOTTIE=true
SET BUILD_GOOGLETEST=true
IF NOT DEFINED BUILD_FFMPEG SET BUILD_FFMPEG=true

SET "INSTALL_DIR=%START_DIR%\avBuilt\%CMAKE_BUILD_TYPE%"

IF %BUILD_FFMPEG% equ true (
    python "%SCRIPT_DIR%..\ffmpeg\build.py" "%~1" --config "%~2" --verify
    IF ERRORLEVEL 1 EXIT /B 1
)

::Ogre
SET "OGRE_TARGET_BRANCH=v3-0"
SET "OGRE_DIR_NAME=ogre2"
SET "OGRE_DIR=%START_DIR%\%OGRE_DIR_NAME%"
SET "OGRE_BIN_DIR=%OGRE_DIR%\build\%CMAKE_BUILD_TYPE%"
SET "OGRE_DEPS_DIR=%START_DIR%\ogre-next-deps"

::Bullet
SET "BULLET_TARGET_BRANCH=master"
SET "BULLET_DIR=%START_DIR%\bullet3"

::Squirrel
SET "SQUIRREL_TARGET_BRANCH=master"
SET "SQUIRREL_DIR=%START_DIR%\squirrel"

::EntityX
SET "ENTITYX_TARGET_BRANCH=master"
SET "ENTITYX_DIR=%START_DIR%\entityx"

::ColibriGUI
SET "COLIBRI_TARGET_BRANCH=master"
SET "COLIBRI_DIR=%START_DIR%\colibri"

::RecastDetour
SET "DETOUR_TARGET_BRANCH=1078bfe346d9bb560faa748c8fde2e7aae73a3ab"
SET "DETOUR_DIR=%START_DIR%\recastdetour"

::SDL2
SET SDL2_TARGET_BRANCH="release-2.32.8"
SET SDL2_DIR="%START_DIR%\SDL2"

::SDL3
SET SDL3_TARGET_BRANCH="release-3.4.22"
SET SDL3_DIR="%START_DIR%\SDL3"

::OpenALSoft
SET "OPENALSOFT_TARGET_BRANCH=1.22.2"
SET "OPENALSOFT_DIR=%START_DIR%\OpenALSoft"
SET "OGG_TARGET_BRANCH=v1.3.6"
SET "OGG_DIR=%START_DIR%\libogg"
SET "VORBIS_TARGET_BRANCH=v1.3.7"
SET "VORBIS_DIR=%START_DIR%\libvorbis"
SET "FLAC_TARGET_BRANCH=1.5.0"
SET "FLAC_DIR=%START_DIR%\flac"
SET "OPUS_TARGET_BRANCH=v1.6.1"
SET "OPUS_DIR=%START_DIR%\opus"
SET "LIBSNDFILE_TARGET_BRANCH=1.1.0"
SET "LIBSNDFILE_DIR=%START_DIR%\libsndfile"

::nativefiledialog
SET NFD_TARGET_BRANCH="master"
SET NFD_DIR="%START_DIR%\nativefiledialog"

::Lottie
SET "LOTTIE_TARGET_BRANCH=master"
SET "LOTTIE_DIR=%START_DIR%/rlottie"

SET GOOGLETEST_DIR="%START_DIR%\googletest"

::Start
cd %START_DIR%

IF %BUILD_OGRE% equ true (
    echo "Building ogre."

    ::Clone
    git clone --branch %OGRE_TARGET_BRANCH% https://github.com/OGRECave/ogre-next %OGRE_DIR%
    git clone --recurse-submodules --shallow-submodules https://github.com/OGRECave/ogre-next-deps %OGRE_DEPS_DIR%

    @REM TODO This should just be build/ as both release and Debug end up in the same location.
    ::Build dependencies first.
    cd %OGRE_DEPS_DIR%
    mkdir "build\%CMAKE_BUILD_TYPE%"
    cd "build\%CMAKE_BUILD_TYPE%"
    cmake -DCMAKE_BUILD_TYPE=Release -DCMAKE_CXX_STANDARD=11 ../..
    ::This performs both the build and install.
    ::Build both debug and release as this solves some Ogre find vulkan issues.
    cmake --build . --target install --config Debug
    cmake --build . --target install --config Release

    ::Build Ogre
    cd %OGRE_DIR%
    ::Lets SceneManager::createItem take a datablock, so the Item's Hlms hash is only calculated once.
    git apply %~dp0..\patches\ogreItemDatablock.diff
    ::Backport of ogre-next master's per-datablock custom pieces and custom properties.
    git apply %~dp0..\patches\ogreDatablockCustomPieces.diff
    @REM NOTE: Remove the debug.
    ::Windows is really strict about who can create a symlink so unfortunately I have to duplicate the build over.
    robocopy "%OGRE_DEPS_DIR%/build/%CMAKE_BUILD_TYPE%/ogredeps" "%OGRE_DIR%/Dependencies" /E
    mkdir %OGRE_BIN_DIR%
    cd %OGRE_BIN_DIR%
    REM OGRE_VULKAN_WINDOW_NULL gives the engine's --headless mode a windowless render
    REM system (--rendersystem Vulkan). D3D11 has no equivalent, so it falls back to a
    REM hidden HWND: nothing appears on screen, but a window station is still required.
    cmake %CMAKE_BUILD_SETTINGS% -DOGRE_BUILD_SAMPLES2=False -DOGRE_VULKAN_WINDOW_NULL=ON -DCMAKE_INSTALL_PREFIX=%INSTALL_DIR%\ogre2 -DOGRE_DEPENDENCIES_DIR=%OGRE_DEPS_DIR%\build\%CMAKE_BUILD_TYPE%\ogredeps ..\..
    cmake --build . --target install %CMAKE_CONFIG_SETTINGS%
)

::Bullet
IF %BUILD_BULLET% equ true (
    echo "building bullet"

    git clone --branch %BULLET_TARGET_BRANCH% https://github.com/bulletphysics/bullet3.git %BULLET_DIR%
    cd %BULLET_DIR%
    mkdir "build\%CMAKE_BUILD_TYPE%"
    cd "build\%CMAKE_BUILD_TYPE%"
    cmake %CMAKE_BUILD_SETTINGS% -DCMAKE_INSTALL_PREFIX=%INSTALL_DIR%\bullet3 -DUSE_MSVC_RUNTIME_LIBRARY_DLL=True ../..
    cmake --build . %CMAKE_CONFIG_SETTINGS%
    @REM cmake --build . --target install
    ::Don't do the provided install for bullet. It had some weirdness.
    mkdir %INSTALL_DIR%\bullet3\include
    mkdir %INSTALL_DIR%\bullet3\lib
    robocopy .\lib\%CMAKE_BUILD_TYPE%\ %INSTALL_DIR%\bullet3\lib *.lib
    robocopy %BULLET_DIR%\src %INSTALL_DIR%\bullet3\include\bullet /S
)

::Squirrel
IF %BUILD_SQUIRREL% equ true (
    echo "building squirrel"

    git clone --branch %SQUIRREL_TARGET_BRANCH% https://github.com/albertodemichelis/squirrel.git %SQUIRREL_DIR%
    cd %SQUIRREL_DIR%
    mkdir "build\%CMAKE_BUILD_TYPE%"
    cd "build\%CMAKE_BUILD_TYPE%"
    cmake %CMAKE_BUILD_SETTINGS% -DCMAKE_INSTALL_PREFIX=%INSTALL_DIR%\squirrel ../..
    cmake --build . %CMAKE_CONFIG_SETTINGS%
    cmake --build . --target install %CMAKE_CONFIG_SETTINGS%
)

::EntityX
IF %BUILD_ENTITYX% equ true (
    echo "building entityX"

    git clone --branch %ENTITYX_TARGET_BRANCH% https://github.com/alecthomas/entityx.git %ENTITYX_DIR%
    cd %ENTITYX_DIR%
    mkdir "build\%CMAKE_BUILD_TYPE%"
    cd "build\%CMAKE_BUILD_TYPE%"
    cmake %CMAKE_BUILD_SETTINGS% -DENTITYX_BUILD_TESTING=False -DENTITYX_BUILD_SHARED=False -DCMAKE_INSTALL_PREFIX=%INSTALL_DIR%\entityx ../..
    cmake --build . %CMAKE_CONFIG_SETTINGS%
    cmake --build . --target install %CMAKE_CONFIG_SETTINGS%
)

::Colibri
IF %BUILD_COLIBRI% equ true (
    echo "building ColibriGUI"
    git clone --recurse-submodules --shallow-submodules --branch %COLIBRI_TARGET_BRANCH% https://github.com/darksylinc/colibrigui.git %COLIBRI_DIR%
    cd %COLIBRI_DIR%
    git apply %~dp0..\patches\colibriSkinChange.diff
    git apply %~dp0..\patches\colibriScrollChange.diff
    git apply %~dp0..\patches\colibriGlyphRefresh.diff
    git apply %~dp0..\patches\colibriWrapFix.diff
    git apply %~dp0..\patches\colibriCapacityCheck.diff
    mkdir "build\%CMAKE_BUILD_TYPE%"

    ::Frustrating bodge I do to get colibri to see the rapidjson include
    mkdir "Dependencies\Ogre\Dependencies\include"
    robocopy "%OGRE_DEPS_DIR%\src\rapidjson" "Dependencies\Ogre\Dependencies\include" /E
    move "Dependencies\Ogre\Dependencies\include\include" "Dependencies\Ogre\Dependencies\include\rapidjson"
    cd "build\%CMAKE_BUILD_TYPE%"
    cmake %CMAKE_BUILD_SETTINGS% -DOGRE_SOURCE=%OGRE_DIR% -DOGRE_BINARIES=%OGRE_BIN_DIR% -DCOLIBRIGUI_LIB_ONLY=TRUE -DCOLIBRIGUI_FLEXIBILITY_LEVEL=2 -DCMAKE_INSTALL_PREFIX=%INSTALL_DIR%\colibri ../..
    cmake --build . %CMAKE_CONFIG_SETTINGS%

    rmdir /S /Q "%INSTALL_DIR%/colibri"
    mkdir "%INSTALL_DIR%/colibri"
    mkdir "%INSTALL_DIR%/colibri/include"
    robocopy "%COLIBRI_DIR%/include/ColibriGui" "%INSTALL_DIR%/colibri/include/ColibriGui" /E
    robocopy "%COLIBRI_DIR%/bin/Data" "%INSTALL_DIR%/colibri/data" /E
    robocopy "%COLIBRI_DIR%/Dependencies" "%INSTALL_DIR%/colibri/dependencies" /E
    robocopy "%COLIBRI_DIR%/Dependencies/sds_library" "%INSTALL_DIR%/sds_library" /E
    mkdir "%INSTALL_DIR%/colibri/lib64"
    mkdir "%INSTALL_DIR%/colibri/bin"
    for /R %COLIBRI_DIR% %%f in (*.lib) do copy %%f "%INSTALL_DIR%/colibri/lib64"
    for /R %COLIBRI_DIR% %%f in (*.dll) do copy %%f "%INSTALL_DIR%/colibri/bin"
)

::RecastDetour
IF %BUILD_DETOUR% equ true (
    echo "building RecastDetour"

    git clone https://github.com/recastnavigation/recastnavigation.git %DETOUR_DIR%
    cd %DETOUR_DIR%
    git checkout %DETOUR_TARGET_BRANCH%
    mkdir "build\%CMAKE_BUILD_TYPE%"
    cd "build\%CMAKE_BUILD_TYPE%"
    cmake %CMAKE_BUILD_SETTINGS% -DRECASTNAVIGATION_DEMO=FALSE -DRECASTNAVIGATION_EXAMPLES=FALSE -DRECASTNAVIGATION_TESTS=FALSE -DCMAKE_INSTALL_PREFIX=%INSTALL_DIR%\recastdetour ../..
    cmake --build . %CMAKE_CONFIG_SETTINGS%
    cmake --build . --target install %CMAKE_CONFIG_SETTINGS%
)

::OpenALSoft
IF %BUILD_OPENALSOFT% equ true (
    echo "building OpenALSoft"

    git clone --branch %OPENALSOFT_TARGET_BRANCH% https://github.com/kcat/openal-soft.git %OPENALSOFT_DIR%
    cd %OPENALSOFT_DIR%
    mkdir "build\%CMAKE_BUILD_TYPE%"
    cd "build\%CMAKE_BUILD_TYPE%"
    cmake %CMAKE_BUILD_SETTINGS% -DCMAKE_INSTALL_PREFIX=%INSTALL_DIR%/OpenALSoft -DLIBTYPE=STATIC ../..
    cmake --build . %CMAKE_CONFIG_SETTINGS%
    cmake --build . --target install %CMAKE_CONFIG_SETTINGS%

    ::ogg, vorbis, flac and opus are needed by libsndfile for ogg vorbis support.
    git clone --branch %OGG_TARGET_BRANCH% https://github.com/xiph/ogg.git %OGG_DIR%
    cd %OGG_DIR%
    mkdir "build\%CMAKE_BUILD_TYPE%"
    cd "build\%CMAKE_BUILD_TYPE%"
    cmake %CMAKE_BUILD_SETTINGS% -DCMAKE_INSTALL_PREFIX=%INSTALL_DIR%/libogg -DBUILD_TESTING=False -DINSTALL_DOCS=False ../..
    cmake --build . %CMAKE_CONFIG_SETTINGS%
    cmake --build . --target install %CMAKE_CONFIG_SETTINGS%

    git clone --branch %VORBIS_TARGET_BRANCH% https://github.com/xiph/vorbis.git %VORBIS_DIR%
    cd %VORBIS_DIR%
    mkdir "build\%CMAKE_BUILD_TYPE%"
    cd "build\%CMAKE_BUILD_TYPE%"
    cmake %CMAKE_BUILD_SETTINGS% -DCMAKE_INSTALL_PREFIX=%INSTALL_DIR%/libvorbis -DCMAKE_PREFIX_PATH=%INSTALL_DIR%/libogg -DCMAKE_POLICY_VERSION_MINIMUM=3.5 ../..
    cmake --build . %CMAKE_CONFIG_SETTINGS%
    cmake --build . --target install %CMAKE_CONFIG_SETTINGS%

    git clone --branch %FLAC_TARGET_BRANCH% https://github.com/xiph/flac.git %FLAC_DIR%
    cd %FLAC_DIR%
    mkdir "build\%CMAKE_BUILD_TYPE%"
    cd "build\%CMAKE_BUILD_TYPE%"
    cmake %CMAKE_BUILD_SETTINGS% -DCMAKE_INSTALL_PREFIX=%INSTALL_DIR%/flac -DCMAKE_PREFIX_PATH=%INSTALL_DIR%/libogg -DBUILD_CXXLIBS=False -DBUILD_PROGRAMS=False -DBUILD_EXAMPLES=False -DBUILD_TESTING=False -DBUILD_DOCS=False -DINSTALL_MANPAGES=False ../..
    cmake --build . %CMAKE_CONFIG_SETTINGS%
    cmake --build . --target install %CMAKE_CONFIG_SETTINGS%

    git clone --branch %OPUS_TARGET_BRANCH% https://github.com/xiph/opus.git %OPUS_DIR%
    cd %OPUS_DIR%
    mkdir "build\%CMAKE_BUILD_TYPE%"
    cd "build\%CMAKE_BUILD_TYPE%"
    cmake %CMAKE_BUILD_SETTINGS% -DCMAKE_INSTALL_PREFIX=%INSTALL_DIR%/opus -DBUILD_TESTING=False ../..
    cmake --build . %CMAKE_CONFIG_SETTINGS%
    cmake --build . --target install %CMAKE_CONFIG_SETTINGS%

    ::libsndfile which is a dependency for audio. Prefer the cmake configs, as the static FLAC target defines FLAC__NO_DLL which MSVC needs.
    git clone --branch %LIBSNDFILE_TARGET_BRANCH% https://github.com/libsndfile/libsndfile.git %LIBSNDFILE_DIR%
    cd %LIBSNDFILE_DIR%
    mkdir "build/%CMAKE_BUILD_TYPE%"
    cd "build/%CMAKE_BUILD_TYPE%"
    cmake %CMAKE_BUILD_SETTINGS% -DCMAKE_INSTALL_PREFIX=%INSTALL_DIR%/libsndfile "-DCMAKE_PREFIX_PATH=%INSTALL_DIR%/libogg;%INSTALL_DIR%/libvorbis;%INSTALL_DIR%/flac;%INSTALL_DIR%/opus" -DCMAKE_FIND_PACKAGE_PREFER_CONFIG=True -DBUILD_PROGRAMS=False -DBUILD_EXAMPLES=False -DBUILD_TESTING=False -DENABLE_MPEG=False -DENABLE_EXTERNAL_LIBS=True -DCMAKE_POLICY_VERSION_MINIMUM=3.5 ../..
    cmake --build . %CMAKE_CONFIG_SETTINGS%
    cmake --build . --target install %CMAKE_CONFIG_SETTINGS%

    ::avEngine only links libsndfile, so merge the codecs into its archive using the lib.exe found by cmake.
    FOR /F "tokens=2 delims==" %%A IN ('findstr /B "CMAKE_AR:" CMakeCache.txt') DO "%%A" /OUT:%INSTALL_DIR%\libsndfile\lib\sndfileCombined.lib %INSTALL_DIR%\libsndfile\lib\sndfile.lib %INSTALL_DIR%\libvorbis\lib\vorbisenc.lib %INSTALL_DIR%\libvorbis\lib\vorbis.lib %INSTALL_DIR%\flac\lib\FLAC.lib %INSTALL_DIR%\opus\lib\opus.lib %INSTALL_DIR%\libogg\lib\ogg.lib
    move /Y %INSTALL_DIR%\libsndfile\lib\sndfileCombined.lib %INSTALL_DIR%\libsndfile\lib\sndfile.lib
)

::nativefiledialog
IF %BUILD_NFD% equ true (
    echo "building nativefiledialog"

    git clone --branch %NFD_TARGET_BRANCH% https://github.com/btzy/nativefiledialog-extended.git %NFD_DIR%
    cd %NFD_DIR%
    mkdir "build/%CMAKE_BUILD_TYPE%"
    cd "build/%CMAKE_BUILD_TYPE%"
    cmake %CMAKE_BUILD_SETTINGS% -DCMAKE_INSTALL_PREFIX=%INSTALL_DIR%/nativefiledialog ../..
    cmake --build . %CMAKE_CONFIG_SETTINGS%
    cmake --build . --target install %CMAKE_CONFIG_SETTINGS%
)

::googletest
IF %BUILD_GOOGLETEST% equ true (
    echo "building googletest"

    git clone https://github.com/google/googletest.git %GOOGLETEST_DIR%
    cd %GOOGLETEST_DIR%
    mkdir "build\%CMAKE_BUILD_TYPE%"
    cd "build\%CMAKE_BUILD_TYPE%"
    ::gtest_force_shared_crt matches the engine's dynamic CRT (/MD, /MDd); without it googletest
    ::defaults to the static CRT and the test binary fails to link with CRT symbol mismatches.
    cmake %CMAKE_BUILD_SETTINGS% -DCMAKE_INSTALL_PREFIX=%INSTALL_DIR%\googletest -Dgtest_force_shared_crt=ON ../..
    cmake --build . %CMAKE_CONFIG_SETTINGS%
    cmake --build . --target install %CMAKE_CONFIG_SETTINGS%
)

cd %INSTALL_DIR%

::SDL2
IF %BUILD_SDL2% equ true (
    echo "building SDL2"

    git clone --branch %SDL2_TARGET_BRANCH% https://github.com/libsdl-org/SDL.git %SDL2_DIR%
    cd %SDL2_DIR%
    mkdir "build/%CMAKE_BUILD_TYPE%"
    cd "build/%CMAKE_BUILD_TYPE%"
    cmake %CMAKE_BUILD_SETTINGS% -DCMAKE_INSTALL_PREFIX=%INSTALL_DIR%/SDL2 ../..
    cmake --build . %CMAKE_CONFIG_SETTINGS%
    cmake --build . --target install %CMAKE_CONFIG_SETTINGS%
)

cd %INSTALL_DIR%

::SDL3
IF %BUILD_SDL3% equ true (
    echo "building SDL3"

    git clone --branch %SDL3_TARGET_BRANCH% https://github.com/libsdl-org/SDL.git %SDL3_DIR%
    cd %SDL3_DIR%
    mkdir "build/%CMAKE_BUILD_TYPE%"
    cd "build/%CMAKE_BUILD_TYPE%"
    cmake %CMAKE_BUILD_SETTINGS% -DCMAKE_INSTALL_PREFIX=%INSTALL_DIR%/SDL3 -DSDL_TEST_LIBRARY=FALSE ../..
    cmake --build . %CMAKE_CONFIG_SETTINGS%
    cmake --build . --target install %CMAKE_CONFIG_SETTINGS%
)

::lottie
IF %BUILD_LOTTIE% equ true (
    echo "building rlottie"

    git clone --branch %LOTTIE_TARGET_BRANCH% https://github.com/Samsung/rlottie.git %LOTTIE_DIR%
    cd %LOTTIE_DIR%
    ::Note: rLottie introduced a broken build (cringe) for Windows to the master branch, and waiting for a PR to go through.
    git checkout e3026b1e1a516fff3c22d2b1b9f26ec864f89a82
    git apply C:\Users\edward\Documents\avBuild\macBuild\lottiePatch.diff
    mkdir "build/%CMAKE_BUILD_TYPE%"
    cd "build/%CMAKE_BUILD_TYPE%"
    cmake %CMAKE_BUILD_SETTINGS% -DBUILD_SHARED_LIBS=True -DCMAKE_INSTALL_PREFIX=%INSTALL_DIR%\rlottie -DLIB_INSTALL_DIR=%INSTALL_DIR%\rlottie ../..
    cmake --build . %CMAKE_CONFIG_SETTINGS%
    cmake --build . --target install %CMAKE_CONFIG_SETTINGS%

    cp %CMAKE_BUILD_TYPE%\rlottie.dll %INSTALL_DIR%\rlottie\
)

::#Clone helper libs that don't directly need compiling.
git clone https://github.com/wjakob/filesystem.git %INSTALL_DIR%\filesystem
git clone --branch v1.13.0 https://github.com/gabime/spdlog.git %INSTALL_DIR%\spdlog
git clone https://github.com/leethomason/tinyxml2.git %INSTALL_DIR%\tinyxml2
git clone --branch v0.15.3 https://github.com/yhirose/cpp-httplib.git %INSTALL_DIR%\cpp-httplib
git clone https://github.com/nothings/stb.git %INSTALL_DIR%\stb

::Copy in the rapidjson provided by ogre, not the latest cloned one.
mkdir %INSTALL_DIR%\rapidjson\include\rapidjson
robocopy %OGRE_DEPS_DIR%\build\%CMAKE_BUILD_TYPE%\ogredeps\include\rapidjson %INSTALL_DIR%\rapidjson\include\rapidjson /E

exit 0

:NoPath
    echo "Please provide a build directory path."
exit 0

:NoBuildType
    echo "Please provide a build type."
exit 0
