# Script to build Scintilla for macOS with most supported build files.
# Current directory should be scintilla/cocoa before running.
# Supports Apple Silicon (M1/M2/M3) ARM64 and Intel x86_64 via universal binaries.

cd ../..

# ************************************************************
# Target 1: Unit tests

echo Unit tests

cd scintilla/test/unit
make clean
# Build universal binary on macOS (arm64 + x86_64)
if [ "$(uname -m)" = "arm64" ] || [ "$(uname -s)" = "Darwin" ]; then
    make CXXFLAGS="-arch arm64 -arch x86_64" test
else
    make test
fi
cd ../../..

# ************************************************************
# Target 2: build framework and test app with Xcode
# Builds universal binary (arm64 + x86_64) targeting macOS 11.0+
# Required for native Apple Silicon (M1/M2/M3) support

echo Building Cocoa-native ScintillaFramework and ScintillaTest

# Determine available SDKs, prefer modern ones for M1 support
ARCHS_FLAGS="ARCHS=arm64\ x86_64 ONLY_ACTIVE_ARCH=NO"

# Try modern SDKs first (required for ARM64 native support), then fall back
for sdk in macosx macosx14.0 macosx13.0 macosx12.0 macosx11.0
do
    xcodebuild -showsdks | grep -q "${sdk}$" || [ "$sdk" = "macosx" ]
    if xcodebuild -showsdks 2>/dev/null | grep -q "${sdk}$" || [ "$sdk" = "macosx" ]
    then
        echo Building with SDK: $sdk
        cd scintilla/cocoa/ScintillaFramework
        xcodebuild clean
        cd ../ScintillaTest
        xcodebuild clean
        cd ../ScintillaFramework
        xcodebuild -sdk $sdk ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO
        cd ../ScintillaTest
        xcodebuild -sdk $sdk ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO
        cd ../../..
        break
    fi
done

# ************************************************************
# Target 3: Qt builds
# Requires Qt development libraries and qmake to be installed

echo Building Qt and PySide

cd scintilla/qt
cd ScintillaEditBase
qmake -spec macx-xcode
xcodebuild clean
xcodebuild ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO
cd ..

cd ScintillaEdit
python3 WidgetGen.py
qmake -spec macx-xcode
xcodebuild clean
xcodebuild ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO
cd ..

cd ../..
