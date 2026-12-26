# Lowkey

Moving wallpapers for Windows 10 and 11 that you can forget are running.

Lowkey is a small native app with no browser engine. It decodes video on the GPU where it can, draws each wallpaper once for all your monitors, and stops completely when nothing is visible.

![Lowkey scenes](docs/scenes.png)

## Install

1. **[Download Lowkey.zip](https://github.com/Benguin25/lowkey/raw/main/download/Lowkey.zip)**.
2. Unzip it somewhere permanent, then run `Lowkey.exe`.
3. Pick a wallpaper. Lowkey lives in the system tray, sometimes behind the `^` arrow.

Windows may show a SmartScreen warning because the app isn't code-signed. Choose **More info > Run anyway** if you're happy to run it, or build it yourself from `src`.

## What it does

- **37 built-in scenes**, drawn live, so there is no loop point
- **Your own files:** mp4, mov, mkv, webm, gif, png, jpg and more, by drag and drop
- **Music scenes** that follow whatever your PC is playing
- **Mouse reactions:** fish scatter, lava blobs drift, scenes lean
- **Multiple monitors:** the same wallpaper on all, one each, or one stretched across
- **Fits your taskbar:** scenes sit above it and carry on behind it
- **Filters** by type (scenes, music, videos, images), tags, favourites and day or night lists, plus search. Right-click a wallpaper to add your own tags
- **Shuffle** on startup or on a timer, from everything, favourites, music scenes, day and night lists, or any filter you set up
- **Per-wallpaper** speed, brightness, colour and tint
- **Sleeps** when windows cover a monitor, when the PC is locked, and (optionally) during fullscreen games

![The Lowkey window](docs/window.png)

## Privacy

Music scenes read the sound your PC is playing, never the microphone, and only while one is on screen. Nothing is recorded, and Lowkey makes no network connections.

## Make your own scene

A scene is one HLSL file. Copy `wallpapers/Lava lamp.hlsl`, edit it and select it in Lowkey. These are available:

| Name | Meaning |
|---|---|
| `iResolution`, `iTime` | size in pixels, seconds |
| `iMouse.xy`, `iMouse.z` | cursor position, and 1 while it is on this monitor |
| `iLean()` | cursor offset from the centre, -1 to 1 |
| `iPulse()`, `iBeat` | 1 on each beat fading to 0, and beats so far |
| `iBand(0..31)` | loudness from bass to treble |
| `iAudio.w` | 1 while following music, 0 for the built-in beat |

`// scale: 4` renders at a quarter of the resolution, and `// fps: 30` sets the frame rate. `// tags: animals, snow` sets the tags it can be filtered by.

## Build

Needs mingw-w64, from MSYS2 on Windows or `apt install g++-mingw-w64-x86-64` on Linux or WSL.

```sh
sh src/build.sh
```

| File | What's in it |
|---|---|
| `src/lowkey.cpp` | desktop windows, render loop, shuffle, tray |
| `src/ui.h` | the Direct2D window |
| `src/audio.h`, `src/beat.h` | sound capture, beat and tempo tracking |
| `src/mp4fix.h` | lossless repair of fragmented MP4 files |

## Uninstall

Turn off **Start with Windows**, right-click the tray icon, choose **Quit**, and delete the folder.

## Thanks

Inspired by [Lively Wallpaper](https://github.com/rocksdanister/lively).
