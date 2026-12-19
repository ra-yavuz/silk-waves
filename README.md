# Silk Waves

Silk Waves is a live wallpaper for KDE Plasma 6 by [Ramazan Yavuz](https://github.com/ra-yavuz). Fine strands of violet, coral and blue light drift across a dark sky. Play a beat to send warm ripples out from the center. Clap or speak to send cool ripples in from both edges. The strands bend and twist where the ripples meet. In silence they settle back into a slow drift.

[![Violet, coral and blue light weaving through a dark star field](docs/silk-waves.png)](https://ra-yavuz.github.io/silk-waves/)

[Watch the 12-second music preview](https://ra-yavuz.github.io/silk-waves/) · [Download the wallpaper](https://github.com/ra-yavuz/silk-waves/releases/download/v1.4.0/silk-waves-1.4.0.zip)

## Install

Download [silk-waves-1.4.0.zip](https://github.com/ra-yavuz/silk-waves/releases/download/v1.4.0/silk-waves-1.4.0.zip). Open a terminal in the download folder and run

```sh
kpackagetool6 --type Plasma/Wallpaper --install silk-waves-1.4.0.zip
```

Right-click the desktop, open the wallpaper settings and choose **Audictorium · Silk Waves** as the wallpaper type. Click **Apply**. The installation is just for your account.

To update an existing installation, replace `--install` with `--upgrade`. Plasma can keep the old animation in memory until your next login. If the controls change but the animation stays the same, save your work, sign out and sign back in.

## Choose what moves the waves

Under **React to**, set the two checkboxes and click **Apply**.

| Desktop audio | Microphone | What happens |
| --- | --- | --- |
| Off | Off | The waves drift at the speed you choose. |
| On | Off | Sound on the default output sends warm ripples outward. This is the default. |
| Off | On | Your voice, claps or a nearby instrument send cool ripples inward. |
| On | On | Both ripples move independently and pass through each other. |

Silk Waves follows changes in each sound level 25 times a second. A sharp attack sends a crest along the strands with a smaller ripple behind it. A held note keeps the strands moving gently. The meters measure loudness, so notes at different pitches can look alike.

The microphone is off by default. If you turn it on, the wallpaper reads the sound level from the default microphone while the animation runs. The setting persists across logins. Muting the input or unchecking **Microphone** and applying the change releases the microphone meter. The wallpaper runs locally and never saves, transcribes or sends audio.

## Fine-tune the motion

- **Mic sensitivity** ranges from 10% to 300%. Start at 100%. Lower it if room noise moves the waves, or raise it for quieter sounds. This setting leaves the system microphone volume alone.
- **Audio response** controls how strongly sound changes the waves and stars. It ranges from 10% to 200%. The default is 100%.
- **Motion speed** ranges from 0% to 300%. The default is 130%. Choose 0% for a still frame.
- **Pause behind maximized windows** is on by default. Pausing releases both meters. Press **Meta+D** to peek at your desktop and resume the animation.

## Compatibility

Silk Waves needs KDE Plasma 6 with hardware-accelerated Qt Quick. It runs without a browser, video player or separate service. The audio features use Plasma Audio Volume (`plasma-pa`) with PulseAudio or PipeWire's PulseAudio compatibility service. If the audio module is missing, the regular animation still runs.

If the waves stay quiet, check the default devices in Plasma's audio settings. Test the microphone by unchecking **Desktop audio**, checking **Microphone**, clicking **Apply** and clapping once with the desktop visible.

Tested on Plasma 6.6.4, Qt 6.10.2 and Wayland with AMD Radeon graphics. The microphone tests used a virtual input.

## Remove

Choose a different wallpaper and click **Apply**. Then run

```sh
kpackagetool6 --type Plasma/Wallpaper --remove org.audictorium.silkwaves
```

## Build from source

The package directory includes compiled shaders. To rebuild them, use Node.js 22 or later
and Qt 6 Shader Baker. Run `node build.js` with `qsb` on your path or set `QSB` to its
executable path. Then install with `kpackagetool6 -t Plasma/Wallpaper -i "$PWD/package"`.

For an optional still and 12-second preview, run `python3 preview.py` with PyQt6,
FFmpeg and a working offscreen OpenGL context. The preview window renders only the artwork.
Use `python3 preview.py --audio music.wav` to render a separate audio-reactive preview
with the first 12 seconds of your music. Add `--mic voice.wav` to simulate the microphone
from a second file. Both files are audible in the preview. Run `python3 test_motion.py`
to check the direction of each ripple and the return to silence without opening audio devices.

## License

Copyright 2026 Ramazan Yavuz. Released under the [MIT License](LICENSE). Provided as is, without warranty. You accept all risk from installing and using this software.
