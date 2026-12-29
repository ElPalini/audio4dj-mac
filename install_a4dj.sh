#!/bin/bash
# a4dj-installer-version: 10
# Builds and installs the Audio 4 DJ driver and its helper service on this Mac, then runs a self-test.
# It asks for your Mac password once. Your audio may cut out for a second while macOS restarts its audio service.
set -e

# what this needs before it can build anything
if [ "$(uname -m)" != "arm64" ]; then
    echo "This driver is for Apple Silicon Macs (M1 or later). This Mac is $(uname -m)."
    exit 1
fi
if ! xcode-select -p >/dev/null 2>&1 || ! command -v clang >/dev/null 2>&1; then
    echo "Apple's Command Line Tools are needed first. Run this, follow the prompts, then run the installer again:"
    echo "    xcode-select --install"
    exit 1
fi
if [ ! -f /opt/homebrew/include/libusb-1.0/libusb.h ] || [ ! -f /opt/homebrew/lib/libusb-1.0.dylib ]; then
    echo "libusb is needed first. Install Homebrew from https://brew.sh, then run this and run the installer again:"
    echo "    brew install libusb"
    exit 1
fi


WORK="$(mktemp -d)"

# use the src folder next to this script if there is one, otherwise download it
SRC=""
if [ -n "${BASH_SOURCE[0]}" ]; then # empty when run by the one-line command
    SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/src"
fi
if [ ! -f "$SRC/a4dj_helper.c" ]; then
    echo "Downloading the source..."
    curl -fsSL https://github.com/bverkron/audio4dj-mac/archive/refs/heads/main.tar.gz -o "$WORK/repo.tar.gz"
    tar -xzf "$WORK/repo.tar.gz" -C "$WORK"
    SRC="$WORK/audio4dj-mac-main/src"
fi

cp "$SRC"/*.c "$SRC"/*.h "$SRC"/Info.plist "$WORK"/
cp "$SRC"/com.saintdesign.audio4dj.helper.plist "$WORK"/helper.plist
cd "$WORK"

echo "Building..."
clang -O2 -Wall -o a4dj-helper a4dj_helper.c -I/opt/homebrew/include/libusb-1.0 -L/opt/homebrew/lib -lusb-1.0 -lm
clang -O2 -Wall -o a4dj-selftest a4dj_selftest.c -framework CoreAudio -framework CoreFoundation -lm
mkdir -p Audio4DJ.driver/Contents/MacOS
cp Info.plist Audio4DJ.driver/Contents/Info.plist
clang -O2 -Wall -bundle -arch arm64 -o Audio4DJ.driver/Contents/MacOS/Audio4DJ A4DJDriver.c -framework CoreAudio -framework CoreFoundation
codesign --force --sign - a4dj-helper
codesign --force --sign - a4dj-selftest
codesign --force --sign - Audio4DJ.driver

echo "Installing (your Mac password may be asked for)..."
sudo mkdir -p /usr/local/libexec /usr/local/bin
sudo cp a4dj-helper /usr/local/libexec/a4dj-helper
sudo chown root:wheel /usr/local/libexec/a4dj-helper
sudo chmod 755 /usr/local/libexec/a4dj-helper
sudo cp a4dj-selftest /usr/local/bin/a4dj-selftest
sudo chmod 755 /usr/local/bin/a4dj-selftest
sudo cp helper.plist /Library/LaunchDaemons/com.saintdesign.audio4dj.helper.plist
sudo chown root:wheel /Library/LaunchDaemons/com.saintdesign.audio4dj.helper.plist
sudo chmod 644 /Library/LaunchDaemons/com.saintdesign.audio4dj.helper.plist
sudo launchctl bootout system/com.saintdesign.audio4dj.helper 2>/dev/null || true
sudo launchctl bootstrap system /Library/LaunchDaemons/com.saintdesign.audio4dj.helper.plist

sudo rm -rf /Library/Audio/Plug-Ins/HAL/Audio4DJ.driver
sudo cp -R Audio4DJ.driver /Library/Audio/Plug-Ins/HAL/
sudo chown -R root:wheel /Library/Audio/Plug-Ins/HAL/Audio4DJ.driver
sudo killall coreaudiod || true

echo ""
echo "Installed. Waiting a few seconds for everything to start, then running the self-test (10 seconds)..."
sleep 8
echo ""
echo "--- helper log (last lines) ---"
tail -n 8 /var/log/a4dj-helper.log 2>/dev/null || echo "(no helper log yet)"
echo ""
echo "--- self-test ---"
/usr/local/bin/a4dj-selftest 10 || true
echo ""
echo "If you report a problem, attach /tmp/a4dj_selftest.dat and /var/log/a4dj-helper.log."