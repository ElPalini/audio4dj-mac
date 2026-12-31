# Audio 4 DJ driver for Macs (Intel and Apple Silicon)

A free, open-source driver that makes the Native Instruments **Audio 4 DJ** work on modern macOS, where NI's own driver no longer runs. It shows up as a normal 4 in / 4 out sound card for Traktor and other audio apps.

This is a modified version of [bverkron/audio4dj-mac](https://github.com/bverkron/audio4dj-mac), which builds on [dommoir/audio4dj-mac](https://github.com/dommoir/audio4dj-mac). Like those, it was made with AI assistance.

I'm a DJ, not a developer, and I maintain this in my spare time. Feel free to open an issue or help others, but I may not be able to reply or fix things.

**Provided as is.** A hobby project with no warranty and no promise of support. Not made, endorsed or supported by Native Instruments; their product names are used only to say which hardware this works with.

## What this version adds

- Intel Macs
- No Homebrew needed: libusb is included and built in
- Fix for silent output when the Mac loses USB audio data under load
- Much lower latency, with three presets and a small settings app to switch between them
- USB audio runs only while an app uses the device
- The device is listed only while it is plugged in
- Only macOS's own audio service can connect to the background service
- The box is reset automatically if it stops answering

## Tested on

| Mac | macOS | Result |
| --- | --- | --- |
| MacBook Pro mid 2014, Intel | Sequoia 15.8.5 (OpenCore Legacy Patcher) | Works with Traktor Pro 4, including timecode vinyl with scratch control. 30 minutes without crackles on the `normal` preset with a 128 sample buffer |
| Apple Silicon | - | This version builds but has not been run. The versions it is based on were used on M1 and M3 |

The `fast` preset has not had a long test yet. The automatic reset of a box that stops answering has only been tested against a simulated one.

Reports from other Macs are welcome, especially Apple Silicon.

## Not supported

Sample rates other than 44.1 kHz, and the box's MIDI ports.

## Install

You need Apple's Command Line Tools. In Terminal, run `xcode-select --install` once.

1. Quit your DJ software, turn the volume down and plug in the Audio 4 DJ, directly rather than through a hub.
2. Download this repository (**Code > Download ZIP**) and unzip it.
3. In Terminal, go to the unzipped folder and run:

   ```bash
   bash install_a4dj.sh
   ```

4. Type your Mac password when asked. Sound cuts out for a second, then a 10 second self-test plays a quiet tone.
5. Choose **Audio 4 DJ** in your DJ software and set it to 44100 Hz.

The script uses `sudo` to install a background service (which runs as root) and an audio driver. Please read it before you run it.

Prefer double-clicking? Open `Install.command` instead of steps 3 and 4. macOS blocks it the first time because it is not signed; allow it under **System Settings > Privacy & Security > Open Anyway**.

### Latency presets

Open **Audio 4 DJ Settings** in your Applications folder and pick one, with your DJ software closed. Or run `bash install_a4dj.sh fast` (or `normal`, `safe`).

| Preset | Reserve in the driver, in + out |
| --- | --- |
| `fast` | about 8 ms |
| `normal` | about 12 ms |
| `safe` | about 41 ms |

The buffer in your DJ software counts on top, twice for timecode. 128 samples is a good start. If you hear crackles, go one step back. Test before you play in public.

## Uninstall

Choose **Uninstall the driver** in Audio 4 DJ Settings, or run:

```bash
bash uninstall_a4dj.sh
```

## If something goes wrong

- **Not in the list:** unplug the box, plug it in again and wait a few seconds.
- **No sound:** run `tail -n 30 /var/log/a4dj-helper.log`. While audio plays you should see "clock settled". "refused a connection" means the access check turned something away; please report that line.
- **Crackles:** the "lost audio" figure in the log shows how much data went missing. It is written every five minutes and when playback ends.
- **Self-test:** `/usr/local/bin/a4dj-selftest 10`

In a report, include your Mac model, macOS version and the log.

## How it works

- `a4dj-helper`, a background service, talks to the box over USB.
- `Audio4DJ.driver`, a Core Audio plug-in, presents it to macOS. The two share audio through shared memory. There is no kernel extension.
- `a4dj-selftest` checks the whole chain.

## Credits and licence

The USB protocol comes from the Linux driver snd-usb-caiaq by Daniel Mack and contributors. The Mac driver is by dommoir, with later work by bverkron.

GNU General Public License, version 2 or later, see [LICENSE](LICENSE). If you share a changed version, keep it under the same licence and include the source.

`libusb/` holds the parts of [libusb](https://libusb.info) 1.0.29 needed on macOS (LGPL-2.1-or-later, see [libusb/COPYING](libusb/COPYING)). One change: `libusb/libusb/os/darwin_usb.c` gives the USB event thread real-time priority.
