# 3DSTok

**Short videos on your Nintendo 3DS.** Scroll a For You feed, post videos straight from the 3DS camera, share stories, and set a profile photo from your 3DS Camera gallery. Videos play on the top screen and the touch screen holds the controls.

> Made for the **New 3DS / New 3DS XL** (it also runs on older models, just slower).
> 3DSTok is a fan-made homebrew app and is not affiliated with TikTok, ByteDance or Nintendo.

---

## Features

- **For You and Following feeds**: swipe up and down on the touch screen (or use the D-pad) to scroll. Videos stream while they download, and the next one loads ahead of time.
- **Likes, comments and follows**: double-tap to like. Comments, follower counts and an Inbox for your activity.
- **Stories**: they show up as ringed bubbles on the Home screen and disappear after 24 hours.
- **Camera**: record with the 3DS camera and mic. Flip between the back and selfie cameras, use the 3-second timer, and pick 15s or 60s.
- **Upload from the SD card**: any video format works (mp4, mov, avi, mkv, webm...).
- **Editor**: add up to 4 text captions (drag them around, change the color and size) and choose from 8 filters.
- **Privacy**: choose who can watch each video (Everyone / Followers / Only me) and who can comment (Everyone / Followers / Off).
- **Profiles**: profile photos picked from your **3DS Camera gallery**, plus a bio and a video grid.
- **Discover**: search people and trending #hashtags.
- **Phone uploads**: open the server's web page on your phone to post from your camera roll.

## How it works

3DSTok has two parts:

| Part | Runs on | What it does |
|---|---|---|
| `3DSTok.3dsx` | Your 3DS | The app |
| `server/` | Your PC | Accounts, videos, comments. Converts every upload into a format the 3DS can play smoothly |

Your 3DS and PC need to be on the **same Wi-Fi**.

## Install

### 1. Run the server on your PC
You need [Node.js](https://nodejs.org) (16 or newer) and [ffmpeg](https://ffmpeg.org).
On Windows: `winget install ffmpeg`.

```
cd server
node server.js
```

It prints the address to type into your 3DS, like `192.168.1.50:3000`. If Windows Firewall asks, click **Allow**. There's nothing to `npm install`.

### 2. Put the app on your 3DS
- **Universal-Updater:** search for **3DSTok** and install it (once it's listed), **or**
- Download `3DSTok.3dsx` from [Releases](../../releases) and copy it to `sdmc:/3ds/` on your SD card.

Open it from the **Homebrew Launcher**.

### 3. Sound
Homebrew audio needs the 3DS's DSP firmware. If you've never done this, run **DSP1** once (it creates `sdmc:/3ds/dspfirm.cdc`). Without it, videos play with no sound.

### 4. First launch
Type in your server address, then **Sign up**.

## Controls

| Action | How |
|---|---|
| Next / previous video | Swipe up/down on the touch screen, or D-pad / Circle Pad |
| Pause | Tap the touch screen, or **A** |
| Like | Double-tap, **X**, or the heart button |
| Comments | **Y**, or the comment button |
| Following / For You | **L** / **R** |
| Record or upload | **+** tab → camera → record button, or **Upload** for the SD card |
| Post a story | Tap **Your story** on Home |
| Profile photo | **Me** tab → **Edit photo** → pick a 3DS Camera photo |
| Exit | **START** |

## Building it yourself

This repo builds automatically with GitHub Actions. Every push builds `3DSTok.3dsx` (download it from the run's **Artifacts**), and pushing a tag like `v1.0.0` attaches it to a Release.

To build on your own PC, install [devkitPro](https://devkitpro.org/wiki/Getting_Started), then:

```
dkp-pacman -S 3ds-dev 3ds-libjpeg-turbo
make
```

## Tech notes

- The server converts uploads with ffmpeg to `.3tk`: 15 fps MJPEG frames (up to 240×240) plus 16 kHz mono audio, in 1-second chunks, so the 3DS never has to decode H.264.
- Playback streams on a background thread, decodes frames with libjpeg-turbo into GPU textures, and syncs the video to the DSP audio clock.
- Filters and text overlays are saved with each video and drawn live by the 3DS, so text stays sharp.
- Built with libctru, citro2d/citro3d and libjpeg-turbo.

## Credits

Made by **Carter**.
