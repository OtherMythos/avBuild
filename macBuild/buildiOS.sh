#!/bin/bash -x

CMAKE_EXEC="cmake"

START_DIR="$1"
if [ -v ${1} ]; then
    echo "Please provide a build directory path."
    exit 1
fi

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"

CMAKE_BUILD_TYPE="Debug"
if [ ${2+x} ]; then
    CMAKE_BUILD_TYPE=${2}
    echo "Build type set to '${2}'"
fi
BUILD_IOS=true

CMAKE_BUILD_SETTINGS="-DCMAKE_BUILD_TYPE=${CMAKE_BUILD_TYPE} -G Xcode"

if [ $BUILD_IOS = true ]; then
    echo "Building for ios"
    CMAKE_BUILD_SETTINGS="${CMAKE_BUILD_SETTINGS} -DCMAKE_SYSTEM_NAME=iOS -DCMAKE_OSX_DEPLOYMENT_TARGET=12.0"
else
    echo "Building for macos"
    CMAKE_BUILD_SETTINGS="${CMAKE_BUILD_SETTINGS} -DCMAKE_OSX_ARCHITECTURES=x86_64"
fi

#Build settings
BUILD_OGRE=true
BUILD_BULLET=true
BUILD_SQUIRREL=true
BUILD_ENTITYX=true
BUILD_COLIBRI=true
BUILD_DETOUR=true
BUILD_SDL2=true
BUILD_SDL3=true
BUILD_OPENALSOFT=true
BUILD_LOTTIE=true

INSTALL_DIR="${START_DIR}/avBuilt/${CMAKE_BUILD_TYPE}"

#Ogre
OGRE_TARGET_BRANCH="v3-0"
OGRE_DIR_NAME="ogre2"
OGRE_DIR="${START_DIR}/${OGRE_DIR_NAME}"
OGRE_BIN_DIR="${OGRE_DIR}/build/${CMAKE_BUILD_TYPE}"
OGRE_DEPS_DIR="${START_DIR}/ogre-next-deps"

#Bullet
BULLET_TARGET_BRANCH="master"
BULLET_DIR="${START_DIR}/bullet3"

#Squirrel
SQUIRREL_TARGET_BRANCH="master"
SQUIRREL_DIR="${START_DIR}/squirrel"

#EntityX
ENTITYX_TARGET_BRANCH="master"
ENTITYX_DIR="${START_DIR}/entityx"

#ColibriGUI
COLIBRI_TARGET_BRANCH="master"
COLIBRI_DIR="${START_DIR}/colibri"

#RecastDetour
DETOUR_TARGET_BRANCH="1078bfe346d9bb560faa748c8fde2e7aae73a3ab"
DETOUR_DIR="${START_DIR}/recastdetour"

#SDL2
SDL2_TARGET_BRANCH="release-2.32.8"
SDL2_DIR="${START_DIR}/SDL2"

#SDL3
SDL3_TARGET_BRANCH="release-3.4.22"
SDL3_DIR="${START_DIR}/SDL3"

#OpenALSoft
OPENALSOFT_TARGET_BRANCH="1.24.3"
OPENALSOFT_DIR="${START_DIR}/OpenALSoft"
OGG_TARGET_BRANCH="v1.3.6"
OGG_DIR="${START_DIR}/libogg"
VORBIS_TARGET_BRANCH="v1.3.7"
VORBIS_DIR="${START_DIR}/libvorbis"
FLAC_TARGET_BRANCH="1.5.0"
FLAC_DIR="${START_DIR}/flac"
OPUS_TARGET_BRANCH="v1.6.1"
OPUS_DIR="${START_DIR}/opus"
LIBSNDFILE_TARGET_BRANCH="master"
LIBSNDFILE_DIR="${START_DIR}/libsndfile"

#Lottie
LOTTIE_TARGET_BRANCH="master"
LOTTIE_DIR="${START_DIR}/rlottie"

GOOGLETEST_DIR="${START_DIR}/googletest"

#Start
cd ${START_DIR}

#Ogre
if [ $BUILD_OGRE = true ]; then
    echo "Building ogre."

    #Clone
    git clone --branch ${OGRE_TARGET_BRANCH} https://github.com/OGRECave/ogre-next ${OGRE_DIR}
    cd ${OGRE_DIR}
    #Lets SceneManager::createItem take a datablock, so the Item's Hlms hash is only calculated once.
    git apply ${SCRIPT_DIR}/../patches/ogreItemDatablock.diff
    #Backport of ogre-next master's per-datablock custom pieces and custom properties.
    git apply ${SCRIPT_DIR}/../patches/ogreDatablockCustomPieces.diff
    #ogre-next's v2-3 into v3-0 merge (be40497) dropped a brace, so the Metal render system doesn't compile.
    git apply ${SCRIPT_DIR}/../patches/ogreMetalWindowMergeFix.diff
    git clone --recurse-submodules --shallow-submodules https://github.com/OGRECave/ogre-next-deps ${OGRE_DEPS_DIR}

    #Build dependencies first.
    cd ${OGRE_DEPS_DIR}
    mkdir -p build/${CMAKE_BUILD_TYPE}
    cd build/${CMAKE_BUILD_TYPE}
    #Force c++11 because freeimage seems broken in places.
    ${CMAKE_EXEC} ${CMAKE_BUILD_SETTINGS} -DOGRE_SIMD_SSE2=0 -DOGRE_BUILD_PLATFORM_APPLE_IOS=1 -DOGREDEPS_BUILD_SHADERC=False -DOGREDEPS_BUILD_REMOTERY=False -DOGREDEPS_BUILD_OPENVR=False -DOGRE_UNITY_BUILD=1 -D OGRE_SIMD_NEON=0 -DOGRE_USE_BOOST=0 -D OGRE_CONFIG_THREAD_PROVIDER=0 -DOGRE_CONFIG_THREADS=0 -DCMAKE_CXX_STANDARD=11 ../..
    xcodebuild -configuration ${CMAKE_BUILD_TYPE} -scheme ALL_BUILD -project OGREDEPS.xcodeproj -destination generic/platform=iOS
    xcodebuild -configuration ${CMAKE_BUILD_TYPE} -scheme install -project OGREDEPS.xcodeproj -destination generic/platform=iOS

    #Build Ogre
    cd ${OGRE_DIR}
    ln -s ${OGRE_DEPS_DIR}/build/${CMAKE_BUILD_TYPE}/ogredeps iOSDependencies
    #This material breaks the samples when using metal.
    mv ${OGRE_DIR}/Samples/Media/2.0/scripts/materials/Common/HiddenAreaMeshVr.material ${OGRE_DIR}/Samples/Media/2.0/scripts/materials/Common/HiddenAreaMeshVr.materialll
    mv ${OGRE_DIR}/Samples/Media/2.0/scripts/materials/Common/RadialDensityMask.material ${OGRE_DIR}/Samples/Media/2.0/scripts/materials/Common/RadialDensityMask.materiallll

    mkdir -p ${OGRE_BIN_DIR}
    cd ${OGRE_BIN_DIR}

    #cmake ${CMAKE_BUILD_SETTINGS} \
    #-DCMAKE_CXX_FLAGS="-I/usr/local/include -F/Library/Frameworks" \
    ${CMAKE_EXEC} -DCMAKE_BUILD_TYPE=${CMAKE_BUILD_TYPE} -G Xcode \
    -DOGRE_BUILD_PLATFORM_APPLE_IOS=1 -DOGRE_SIMD_SSE2=0 -DOGRE_BUILD_SAMPLES2=False \
    -DOGRE_BUILD_RENDERSYSTEM_METAL=1 -DOGRE_USE_BOOST=0 -DOGRE_CONFIG_THREAD_PROVIDER=0 -DOGRE_CONFIG_THREADS=0 -DOGRE_UNITY_BUILD=0 -DOGRE_SIMD_NEON=0 -DOGRE_BUILD_TESTS=0 \
    -DCMAKE_INSTALL_PREFIX=${INSTALL_DIR}/ogre2 -DCMAKE_CXX_STANDARD=11 -DOGRE_BUILD_RENDERSYSTEM_GL3PLUS=OFF ../..
    #Slight hack to remove some macOS frameworks the cmake function was adding.
    sed -i '' '/FRAMEWORK_SEARCH_PATHS/d' OGRE-Next.xcodeproj/project.pbxproj
    xcodebuild -configuration ${CMAKE_BUILD_TYPE} -scheme ALL_BUILD -project OGRE-Next.xcodeproj -destination generic/platform=iOS

    #Sooo it seems install is broken when building for ios.
    #So I work around it with this. Slightly hacky unfortunately.
    rm -rf ${INSTALL_DIR}/ogre2
    mkdir -p ${INSTALL_DIR}/ogre2
    cp -r ${OGRE_DIR}/Samples/Media ${INSTALL_DIR}/ogre2
    mkdir -p ${INSTALL_DIR}/ogre2/include/OGRE
    cp -r ${OGRE_DIR}/OgreMain/include/* ${INSTALL_DIR}/ogre2/include/OGRE
    cp ${OGRE_DIR}/build/${CMAKE_BUILD_TYPE}/include/* ${INSTALL_DIR}/ogre2/include/OGRE
    mkdir -p ${INSTALL_DIR}/ogre2/lib/${CMAKE_BUILD_TYPE}
    find ${OGRE_DIR}/build/${CMAKE_BUILD_TYPE}/lib/iphoneos -name "*.a" -type f -exec cp {} ${INSTALL_DIR}/ogre2/lib/${CMAKE_BUILD_TYPE} \;

    mkdir -p ${INSTALL_DIR}/ogre2/include/OGRE/Hlms/Pbs
    mkdir -p ${INSTALL_DIR}/ogre2/include/OGRE/Hlms/Common
    mkdir -p ${INSTALL_DIR}/ogre2/include/OGRE/Hlms/Unlit
    cp -r ${OGRE_DIR}/Components/Hlms/Common/include/* ${INSTALL_DIR}/ogre2/include/OGRE/Hlms/Common
    cp -r ${OGRE_DIR}/Components/Hlms/Pbs/include/* ${INSTALL_DIR}/ogre2/include/OGRE/Hlms/Pbs
    cp -r ${OGRE_DIR}/Components/Hlms/Unlit/include/* ${INSTALL_DIR}/ogre2/include/OGRE/Hlms/Unlit
    mkdir -p ${INSTALL_DIR}/ogre2/include/OGRE/RenderSystems/Metal
    cp -r ${OGRE_DIR}/RenderSystems/Metal/include/* ${INSTALL_DIR}/ogre2/include/OGRE/RenderSystems/Metal
    mkdir -p ${INSTALL_DIR}/ogre2/include/OGRE/Plugins/ParticleFX
    cp -r ${OGRE_DIR}/PlugIns/ParticleFX/include/* ${INSTALL_DIR}/ogre2/include/OGRE/Plugins/ParticleFX

    cp -r ${OGRE_DIR}/iOSDependencies/ ${INSTALL_DIR}/ogre2/iOSDependencies
else
    echo "Skipping ogre build"
fi

#Bullet
if [ $BUILD_BULLET = true ]; then
    echo "building bullet"

    git clone --branch ${BULLET_TARGET_BRANCH} https://github.com/bulletphysics/bullet3.git ${BULLET_DIR}
    cd ${BULLET_DIR}
    mkdir -p build/${CMAKE_BUILD_TYPE}
    cd build/${CMAKE_BUILD_TYPE}
    ${CMAKE_EXEC} ${CMAKE_BUILD_SETTINGS} -DCMAKE_INSTALL_PREFIX=${INSTALL_DIR}/bullet3 -DINSTALL_LIBS=True \
        -DBUILD_BULLET_ROBOTICS_EXTRA=False -DBUILD_BULLET_ROBOTICS_GUI_EXTRA=False -DBUILD_BULLET2_DEMOS=False -DBUILD_CPU_DEMOS=False -DBUILD_OPENGL3_DEMOS=False -DBUILD_UNIT_TESTS=False -DBUILD_EXTRAS=False ../..
    xcodebuild -configuration ${CMAKE_BUILD_TYPE} -scheme ALL_BUILD -project BULLET_PHYSICS.xcodeproj -destination generic/platform=iOS
    xcodebuild -configuration ${CMAKE_BUILD_TYPE} -scheme install -project BULLET_PHYSICS.xcodeproj -destination generic/platform=iOS
    # -destination generic/platform=ios
else
    echo "Skipping bullet build"
fi

#Squirrel
if [ $BUILD_SQUIRREL = true ]; then
    echo "building squirrel"

    git clone --branch ${SQUIRREL_TARGET_BRANCH} https://github.com/albertodemichelis/squirrel.git ${SQUIRREL_DIR}
    cd ${SQUIRREL_DIR}
    mkdir -p build/${CMAKE_BUILD_TYPE}
    cd build/${CMAKE_BUILD_TYPE}
    ${CMAKE_EXEC} ${CMAKE_BUILD_SETTINGS} -DDISABLE_DYNAMIC=True -DSQ_DISABLE_INTERPRETER=True -DCMAKE_INSTALL_PREFIX=${INSTALL_DIR}/squirrel -DCMAKE_CXX_FLAGS="-DIOS" ../..

    xcodebuild -configuration ${CMAKE_BUILD_TYPE} -scheme ALL_BUILD -project squirrel.xcodeproj -destination generic/platform=iOS
    xcodebuild -configuration ${CMAKE_BUILD_TYPE} -scheme install -project squirrel.xcodeproj -destination generic/platform=iOS
else
    echo "Skipping squirrel build"
fi

#EntityX
if [ $BUILD_ENTITYX = true ]; then
    echo "building entityX"

    git clone --branch ${ENTITYX_TARGET_BRANCH} https://github.com/alecthomas/entityx.git ${ENTITYX_DIR}
    cd ${ENTITYX_DIR}
    mkdir -p build/${CMAKE_BUILD_TYPE}
    cd build/${CMAKE_BUILD_TYPE}
    ${CMAKE_EXEC} ${CMAKE_BUILD_SETTINGS} -DENTITYX_BUILD_TESTING=False -DENTITYX_BUILD_SHARED=False -DENTITYX_BUILD_TESTING=False -DENTITYX_RUN_BENCHMARKS=False -DCMAKE_INSTALL_PREFIX=${INSTALL_DIR}/entityx ../..
    xcodebuild -configuration ${CMAKE_BUILD_TYPE} -scheme ALL_BUILD -project EntityX.xcodeproj -destination generic/platform=iOS
    xcodebuild -configuration ${CMAKE_BUILD_TYPE} -scheme install -project EntityX.xcodeproj -destination generic/platform=iOS
else
    echo "Skipping entityX build"
fi

#ColibriGUI
if [ $BUILD_COLIBRI = true ]; then
    echo "building ColibriGUI"

    git clone --recurse-submodules --shallow-submodules --branch ${COLIBRI_TARGET_BRANCH} https://github.com/darksylinc/colibrigui.git ${COLIBRI_DIR}
    cd ${COLIBRI_DIR}
    cd Dependencies
    rm Ogre
    #Link relative to the build directory, not the container.
    ln -s ../../${OGRE_DIR_NAME} Ogre
    cd ..

    cd Dependencies/sds_library
    git apply ${SCRIPT_DIR}/iosSdsDiff.diff
    cd ..
    mkdir ${INSTALL_DIR}/sds_library
    cp -r sds_library/include ${INSTALL_DIR}/sds_library
    cd ${COLIBRI_DIR}
    git apply ${SCRIPT_DIR}/../patches/colibriSkinChange.diff
    git apply ${SCRIPT_DIR}/../patches/colibriScrollChange.diff
    git apply ${SCRIPT_DIR}/../patches/colibriGlyphRefresh.diff
    git apply ${SCRIPT_DIR}/../patches/colibriWrapFix.diff
    git apply ${SCRIPT_DIR}/../patches/colibriCapacityCheck.diff

    mkdir -p build/${CMAKE_BUILD_TYPE}
    cd build/${CMAKE_BUILD_TYPE}
    #Force c++11 to solve some problems with bleeding edge compilers.
    ${CMAKE_EXEC} ${CMAKE_BUILD_SETTINGS} -DOGRE_SOURCE=${OGRE_DIR} -DOGRE_BINARIES=${OGRE_BIN_DIR} -DAPPLE_IOS=TRUE -DCOLIBRIGUI_LIB_ONLY=TRUE -DCMAKE_INSTALL_PREFIX=${INSTALL_DIR}/colibri -DCOLIBRIGUI_FLEXIBILITY_LEVEL=2 -DCMAKE_CXX_FLAGS="${CMAKE_CXX_FLAGS} -std=c++11" ../..
    #Don't build ALL_BUILD as it tries to build a shared zlib which is an issue in ios.
    xcodebuild -configuration ${CMAKE_BUILD_TYPE} -scheme ColibriGui -project ColibriGui.xcodeproj -destination generic/platform=iOS

    #Custom install for colibrigui, as the cmake install gave me problems.

    INSTALL_BASE=${INSTALL_DIR}/colibri
    rm -rf ${INSTALL_BASE}
    mkdir ${INSTALL_BASE}
    mkdir -p ${INSTALL_BASE}/include
    cp -r ${COLIBRI_DIR}/include/ColibriGui ${INSTALL_BASE}/include/ColibriGui
    cp -r ${COLIBRI_DIR}/bin/Data ${INSTALL_BASE}/data
    #Have to specify these flags to prevent the symlink being copied.
    #This is different from the gnu cp flags because macos uses bsd commands.
    cp -RH ${COLIBRI_DIR}/Dependencies ${INSTALL_BASE}/dependencies
    mkdir -p ${INSTALL_BASE}/lib64
    cd ${COLIBRI_DIR}
    find . -name "*.a" -type f -exec cp {} ${INSTALL_BASE}/lib64 \;
else
    echo "Skipping colibri build"
fi

#RecastDetour
if [ $BUILD_DETOUR = true ]; then
    echo "building RecastDetour"

    git clone https://github.com/recastnavigation/recastnavigation.git ${DETOUR_DIR}
    cd ${DETOUR_DIR}
    git checkout ${DETOUR_TARGET_BRANCH}
    mkdir -p build/${CMAKE_BUILD_TYPE}
    cd build/${CMAKE_BUILD_TYPE}
    ${CMAKE_EXEC} ${CMAKE_BUILD_SETTINGS} -DCMAKE_INSTALL_PREFIX=${INSTALL_DIR}/recastdetour -DRECASTNAVIGATION_DEMO=FALSE -DRECASTNAVIGATION_EXAMPLES=FALSE -DRECASTNAVIGATION_TESTS=FALSE ../..
    xcodebuild -configuration ${CMAKE_BUILD_TYPE} -scheme ALL_BUILD -project RecastNavigation.xcodeproj -destination generic/platform=iOS
    xcodebuild -configuration ${CMAKE_BUILD_TYPE} -scheme install -project RecastNavigation.xcodeproj -destination generic/platform=iOS
else
    echo "Skipping RecastDetour build"
fi

#SDL2
#Generally provided by the distro and dependencies as well, however it's convenient for the windows build.
if [ $BUILD_SDL2 = true ]; then
    echo "building SDL2"
    cd $START_DIR

    git clone --branch ${SDL2_TARGET_BRANCH} https://github.com/libsdl-org/SDL.git ${SDL2_DIR}
    cd ${SDL2_DIR}
    mkdir -p build/${CMAKE_BUILD_TYPE}
    cd build/${CMAKE_BUILD_TYPE}

    ${CMAKE_EXEC} ${CMAKE_BUILD_SETTINGS} -DCMAKE_INSTALL_PREFIX=${INSTALL_DIR}/SDL2 -DSDL_SHARED=FALSE -DSDL_HIDAPI=OFF ../..
    xcodebuild -configuration ${CMAKE_BUILD_TYPE} -scheme ALL_BUILD -project SDL2.xcodeproj -destination generic/platform=iOS
    xcodebuild -configuration ${CMAKE_BUILD_TYPE} -scheme install -project SDL2.xcodeproj -destination generic/platform=iOS
    #cp -r ${SDL2_DIR}/src/main/ ${INSTALL_DIR}/SDL2/main/
    cp -r ${SDL2_DIR}/src/ ${INSTALL_DIR}/SDL2/src
else
    echo "Skipping SDL2 build"
fi

#SDL3
#SDL3's main is header only, so unlike SDL2 no sources need copying.
if [ $BUILD_SDL3 = true ]; then
    echo "building SDL3"
    cd $START_DIR

    git clone --branch ${SDL3_TARGET_BRANCH} https://github.com/libsdl-org/SDL.git ${SDL3_DIR}
    cd ${SDL3_DIR}
    mkdir -p build/${CMAKE_BUILD_TYPE}
    cd build/${CMAKE_BUILD_TYPE}

    ${CMAKE_EXEC} ${CMAKE_BUILD_SETTINGS} -DCMAKE_INSTALL_PREFIX=${INSTALL_DIR}/SDL3 -DSDL_SHARED=FALSE -DSDL_STATIC=TRUE -DSDL_HIDAPI=OFF -DSDL_TEST_LIBRARY=FALSE ../..
    xcodebuild -configuration ${CMAKE_BUILD_TYPE} -scheme ALL_BUILD -project SDL3.xcodeproj -destination generic/platform=iOS
    xcodebuild -configuration ${CMAKE_BUILD_TYPE} -scheme install -project SDL3.xcodeproj -destination generic/platform=iOS
else
    echo "Skipping SDL3 build"
fi

#OpenALSoft
if [ $BUILD_OPENALSOFT = true ]; then
    echo "building OpenALSoft"

    git clone --branch ${OPENALSOFT_TARGET_BRANCH} https://github.com/kcat/openal-soft.git ${OPENALSOFT_DIR}
    cd ${OPENALSOFT_DIR}
    mkdir -p build/${CMAKE_BUILD_TYPE}
    cd build/${CMAKE_BUILD_TYPE}
    ${CMAKE_EXEC} ${CMAKE_BUILD_SETTINGS} -DCMAKE_INSTALL_PREFIX=${INSTALL_DIR}/OpenALSoft -DLIBTYPE=STATIC -DALSOFT_EXAMPLES=False -DALSOFT_UTILS=False ../..
    xcodebuild -configuration ${CMAKE_BUILD_TYPE} -scheme ALL_BUILD -project OpenAL.xcodeproj -destination generic/platform=iOS
    xcodebuild -configuration ${CMAKE_BUILD_TYPE} -scheme install -project OpenAL.xcodeproj -destination generic/platform=iOS

    #ogg, vorbis, flac and opus are needed by libsndfile for ogg vorbis support.
    git clone --branch ${OGG_TARGET_BRANCH} https://github.com/xiph/ogg.git ${OGG_DIR}
    cd ${OGG_DIR}
    mkdir -p build/${CMAKE_BUILD_TYPE}
    cd build/${CMAKE_BUILD_TYPE}
    ${CMAKE_EXEC} ${CMAKE_BUILD_SETTINGS} -DCMAKE_INSTALL_PREFIX=${INSTALL_DIR}/libogg -DBUILD_TESTING=False -DINSTALL_DOCS=False ../..
    xcodebuild -configuration ${CMAKE_BUILD_TYPE} -scheme ALL_BUILD -project ogg.xcodeproj -destination generic/platform=iOS
    xcodebuild -configuration ${CMAKE_BUILD_TYPE} -scheme install -project ogg.xcodeproj -destination generic/platform=iOS

    git clone --branch ${VORBIS_TARGET_BRANCH} https://github.com/xiph/vorbis.git ${VORBIS_DIR}
    cd ${VORBIS_DIR}
    mkdir -p build/${CMAKE_BUILD_TYPE}
    cd build/${CMAKE_BUILD_TYPE}
    ${CMAKE_EXEC} ${CMAKE_BUILD_SETTINGS} -DCMAKE_INSTALL_PREFIX=${INSTALL_DIR}/libvorbis -DCMAKE_PREFIX_PATH=${INSTALL_DIR}/libogg -DCMAKE_FIND_ROOT_PATH=${INSTALL_DIR} -DCMAKE_POLICY_VERSION_MINIMUM=3.5 ../..
    xcodebuild -configuration ${CMAKE_BUILD_TYPE} -scheme ALL_BUILD -project vorbis.xcodeproj -destination generic/platform=iOS
    xcodebuild -configuration ${CMAKE_BUILD_TYPE} -scheme install -project vorbis.xcodeproj -destination generic/platform=iOS

    git clone --branch ${FLAC_TARGET_BRANCH} https://github.com/xiph/flac.git ${FLAC_DIR}
    cd ${FLAC_DIR}
    mkdir -p build/${CMAKE_BUILD_TYPE}
    cd build/${CMAKE_BUILD_TYPE}
    ${CMAKE_EXEC} ${CMAKE_BUILD_SETTINGS} -DCMAKE_INSTALL_PREFIX=${INSTALL_DIR}/flac -DCMAKE_PREFIX_PATH=${INSTALL_DIR}/libogg -DCMAKE_FIND_ROOT_PATH=${INSTALL_DIR} -DBUILD_CXXLIBS=False -DBUILD_PROGRAMS=False -DBUILD_EXAMPLES=False -DBUILD_TESTING=False -DBUILD_DOCS=False -DINSTALL_MANPAGES=False ../..
    xcodebuild -configuration ${CMAKE_BUILD_TYPE} -scheme ALL_BUILD -project FLAC.xcodeproj -destination generic/platform=iOS
    xcodebuild -configuration ${CMAKE_BUILD_TYPE} -scheme install -project FLAC.xcodeproj -destination generic/platform=iOS

    git clone --branch ${OPUS_TARGET_BRANCH} https://github.com/xiph/opus.git ${OPUS_DIR}
    cd ${OPUS_DIR}
    mkdir -p build/${CMAKE_BUILD_TYPE}
    cd build/${CMAKE_BUILD_TYPE}
    ${CMAKE_EXEC} ${CMAKE_BUILD_SETTINGS} -DCMAKE_INSTALL_PREFIX=${INSTALL_DIR}/opus -DBUILD_TESTING=False ../..
    xcodebuild -configuration ${CMAKE_BUILD_TYPE} -scheme ALL_BUILD -project Opus.xcodeproj -destination generic/platform=iOS
    xcodebuild -configuration ${CMAKE_BUILD_TYPE} -scheme install -project Opus.xcodeproj -destination generic/platform=iOS

    #libsndfile which is a dependency for audio.
    git clone --branch ${LIBSNDFILE_TARGET_BRANCH} https://github.com/libsndfile/libsndfile.git ${LIBSNDFILE_DIR}
    cd ${LIBSNDFILE_DIR}
    mkdir -p build/${CMAKE_BUILD_TYPE}
    cd build/${CMAKE_BUILD_TYPE}
    ${CMAKE_EXEC} ${CMAKE_BUILD_SETTINGS} -DCMAKE_INSTALL_PREFIX=${INSTALL_DIR}/libsndfile "-DCMAKE_PREFIX_PATH=${INSTALL_DIR}/libogg;${INSTALL_DIR}/libvorbis;${INSTALL_DIR}/flac;${INSTALL_DIR}/opus" -DCMAKE_FIND_ROOT_PATH=${INSTALL_DIR} -DBUILD_PROGRAMS=OFF -DBUILD_EXAMPLES=OFF -DBUILD_TESTING=OFF -DENABLE_EXTERNAL_LIBS=True ../..
    xcodebuild -configuration ${CMAKE_BUILD_TYPE} -scheme sndfile -project libsndfile.xcodeproj -destination generic/platform=iOS
    xcodebuild -configuration ${CMAKE_BUILD_TYPE} -scheme install -project libsndfile.xcodeproj -destination generic/platform=iOS

    #avEngine only links libsndfile, so merge the codecs into its archive.
    cd ${INSTALL_DIR}/libsndfile/lib
    libtool -static -o libsndfileCombined.a libsndfile.a ${INSTALL_DIR}/libvorbis/lib/libvorbisenc.a ${INSTALL_DIR}/libvorbis/lib/libvorbis.a ${INSTALL_DIR}/flac/lib/libFLAC.a ${INSTALL_DIR}/opus/lib/libopus.a ${INSTALL_DIR}/libogg/lib/libogg.a
    mv libsndfileCombined.a libsndfile.a
else
    echo "Skipping OpenALSoft build"
fi

#lottie
if [ $BUILD_LOTTIE = true ]; then
    echo "building rlottie"

    git clone --branch ${LOTTIE_TARGET_BRANCH} https://github.com/Samsung/rlottie.git ${LOTTIE_DIR}
    cd ${LOTTIE_DIR}
    git apply ${SCRIPT_DIR}/lottiePatch.diff
    sed -i '' '/add_subdirectory(example)/d' CMakeLists.txt
    mkdir -p build/${CMAKE_BUILD_TYPE}
    cd build/${CMAKE_BUILD_TYPE}
    ${CMAKE_EXEC} ${CMAKE_BUILD_SETTINGS} -DBUILD_SHARED_LIBS=False -DLOTTIE_MODULE=False -DCMAKE_INSTALL_PREFIX=${INSTALL_DIR}/rlottie -DLIB_INSTALL_DIR=${INSTALL_DIR}/rlottie ../..
    xcodebuild -configuration ${CMAKE_BUILD_TYPE} -scheme ALL_BUILD -project rlottie.xcodeproj -destination generic/platform=iOS
    xcodebuild -configuration ${CMAKE_BUILD_TYPE} -scheme install -project rlottie.xcodeproj -destination generic/platform=iOS
else
    echo "Skipping nativefiledialog build"
fi

#googletest
    echo "building googletest"

    git clone https://github.com/google/googletest.git ${GOOGLETEST_DIR}
    cd ${GOOGLETEST_DIR}
    mkdir -p build/${CMAKE_BUILD_TYPE}
    cd build/${CMAKE_BUILD_TYPE}
    ${CMAKE_EXEC} ${CMAKE_BUILD_SETTINGS} -DCMAKE_INSTALL_PREFIX=${INSTALL_DIR}/googletest ../..
    xcodebuild -configuration ${CMAKE_BUILD_TYPE} -scheme ALL_BUILD -project googletest-distribution.xcodeproj -destination generic/platform=iOS
    xcodebuild -configuration ${CMAKE_BUILD_TYPE} -scheme install -project googletest-distribution.xcodeproj -destination generic/platform=iOS

#Clone helper libs that don't directly need compiling.
cd ${START_DIR}
git clone https://github.com/wjakob/filesystem.git ${INSTALL_DIR}/filesystem
git clone --branch v1.13.0 https://github.com/gabime/spdlog.git ${INSTALL_DIR}/spdlog
git clone https://github.com/leethomason/tinyxml2.git ${INSTALL_DIR}/tinyxml2
#git clone https://github.com/Tencent/rapidjson.git ${INSTALL_DIR}/rapidjson
git clone --branch v0.15.3 https://github.com/yhirose/cpp-httplib.git ${INSTALL_DIR}/cpp-httplib
git clone https://github.com/nothings/stb.git ${INSTALL_DIR}/stb

#Copy in the rapidjson provided by ogre, not the latest cloned one.
mkdir -p ${INSTALL_DIR}/rapidjson/include
cp -r ${OGRE_DEPS_DIR}/build/${CMAKE_BUILD_TYPE}/ogredeps/include/rapidjson ${INSTALL_DIR}/rapidjson/include
