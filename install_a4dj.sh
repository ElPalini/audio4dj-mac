#!/bin/bash
# Builds and installs the Audio 4 DJ driver and its helper service on this Mac, then runs a self-test.
# Usage: bash install_a4dj.sh [fast|normal|safe]
#
# Based on install_a4dj.sh from https://github.com/bverkron/audio4dj-mac (GPL-2.0-or-later).
# Modified 2026-12-31: Intel support, bundled libusb (no Homebrew needed), latency presets, settings app.
set -e

PRESET="$1"
if [ -z "$PRESET" ]; then # keep the current setting when updating
    PRESET="$(cat /usr/local/libexec/audio4dj/current 2>/dev/null || true)"
fi
case "$PRESET" in
    fast|normal|safe) ;;
    "") PRESET=normal ;;
    *) echo "Unknown preset: $PRESET (use fast, normal or safe)"; exit 1 ;;
esac
flags() { # latency preset -> build settings, in frames at 44.1 kHz
    case "$1" in
        fast)   echo "-DkInputSafetyOffset=192 -DkOutputSafetyOffset=64 -DOUT_DELAY_FRAMES=96" ;;
        normal) echo "-DkInputSafetyOffset=256 -DkOutputSafetyOffset=128 -DOUT_DELAY_FRAMES=128" ;;
        safe)   echo "-DkInputSafetyOffset=1024 -DkOutputSafetyOffset=256 -DOUT_DELAY_FRAMES=512" ;;
    esac
}

ARCH="$(uname -m)"
case "$ARCH" in
    x86_64|arm64) ;;
    *) echo "This driver is for Intel and Apple Silicon Macs. This one is $ARCH."; exit 1 ;;
esac
if ! xcode-select -p >/dev/null 2>&1; then
    echo "Apple's Command Line Tools are needed first. Run this, follow the prompts, then run the installer again:"
    echo "    xcode-select --install"
    exit 1
fi

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
cp "$HERE"/src/* "$HERE"/app/* "$WORK"/
cp -R "$HERE"/libusb "$WORK"/libusb
cd "$WORK"

CC="${CC:-clang -arch $ARCH}"
echo "Building for $ARCH (this can take a minute) ..."
U=libusb/libusb
for f in core descriptor hotplug io strerror sync os/darwin_usb os/events_posix os/threads_posix; do
    $CC -O2 -w -c -Ilibusb/Xcode -I$U -I$U/os -o "$(basename $f).o" $U/$f.c
done
mkdir out
for P in fast normal safe; do
    D=out/$P/Audio4DJ.driver/Contents
    mkdir -p $D/MacOS
    cp Info.plist $D/Info.plist
    $CC -O2 -w $(flags $P) -o out/$P/a4dj-helper a4dj_helper.c *.o -I$U -framework IOKit -framework CoreFoundation -framework Security -lm
    $CC -O2 -w $(flags $P) -bundle -o $D/MacOS/Audio4DJ A4DJDriver.c -framework CoreAudio -framework CoreFoundation
done
$CC -O2 -w -o a4dj-selftest a4dj_selftest.c -framework CoreAudio -framework CoreFoundation -lm
[ -n "$BUILD_ONLY" ] && { cp -R out/* a4dj-selftest "$BUILD_ONLY"/; exit 0; }
for P in fast normal safe; do
    codesign --force --sign - out/$P/a4dj-helper
    codesign --force --sign - out/$P/Audio4DJ.driver
done
codesign --force --sign - a4dj-selftest
APP="Audio 4 DJ Settings.app"
osacompile -o "$APP" settings.applescript || echo "(The settings app could not be built. The driver works without it.)"

echo "Installing with latency preset: $PRESET"
echo "Type your Mac password if asked. Nothing shows while you type."
BASE=/usr/local/libexec/audio4dj
sudo mkdir -p /usr/local/bin "$BASE"
sudo rm -rf "$BASE/fast" "$BASE/normal" "$BASE/safe"
sudo cp -R out/fast out/normal out/safe "$BASE/"
sudo cp com.saintdesign.audio4dj.helper.plist "$BASE/"
sudo install -m 755 a4dj-setup "$BASE/a4dj-setup"
sudo install -m 755 a4dj-selftest /usr/local/bin/a4dj-selftest
sudo chown -R root:wheel "$BASE" /usr/local/bin/a4dj-selftest
sudo chmod -R go-w "$BASE"
if [ -d "$APP" ]; then
    sudo rm -rf "/Applications/$APP"
    sudo cp -R "$APP" /Applications/
    sudo chown -R root:wheel "/Applications/$APP"
fi
sudo "$BASE/a4dj-setup" "$PRESET"

echo ""
echo "Installed. In a few seconds a 10 second self-test plays a quiet tone..."
sleep 8
echo "--- self-test (the Audio 4 DJ has to be plugged in) ---"
/usr/local/bin/a4dj-selftest 10 || true
echo "--- helper log ---"
tail -n 15 /var/log/a4dj-helper.log 2>/dev/null || echo "(no helper log yet)"
echo ""
echo "To change the latency or uninstall, open \"Audio 4 DJ Settings\" in your Applications folder."
