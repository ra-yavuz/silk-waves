# Silk Waves

Silk Waves is a live wallpaper for KDE Plasma 6 by [Ramazan Yavuz](https://github.com/ra-yavuz). Three ribbons of light flow from left to right at slightly different speeds. Follow a crest across the screen and watch the strands weave around it. The motion continues in silence.

[![Violet, coral and blue light weaving through a dark star field](docs/silk-waves.png)](https://ra-yavuz.github.io/silk-waves/)

[Watch the 12-second preview](https://ra-yavuz.github.io/silk-waves/) · [Get the latest release](https://github.com/ra-yavuz/silk-waves/releases/latest)

## Install

Choose one package for your system.

- [Spectrum for Linux x86-64](https://github.com/ra-yavuz/silk-waves/releases/download/v1.6.0/silk-waves-1.6.0-x86_64.zip) gives 219 strands their own overlapping frequency bands. Bass folds the ribbons, treble scatters sparks and your voice opens a blue arc. The included native module was built on Ubuntu 26.04 with Qt 6.10.2 and glibc 2.43.
- [Lightweight ZIP](https://github.com/ra-yavuz/silk-waves/releases/download/v1.6.0/silk-waves-1.6.0.zip) gives you the same continuous flow with ripples driven by the volume of each source. It has no native audio module. Use this on other architectures or older systems, or build Spectrum locally.

Open a terminal in the download folder. For Spectrum, run

```sh
kpackagetool6 --type Plasma/Wallpaper --install silk-waves-1.6.0-x86_64.zip
```

For the lightweight package, use `silk-waves-1.6.0.zip` as the filename.

Right-click the desktop, open the wallpaper settings and choose **Audictorium · Silk Waves** as the wallpaper type. Click **Apply**. The installation is just for your account.

To update an existing installation, replace `--install` with `--upgrade`. Plasma can keep the old animation in memory until your next login. If the controls change but the animation stays the same, save your work, sign out and sign back in.

## Choose what moves the waves

Under **React to**, set the two checkboxes and click **Apply**.

| Desktop audio | Microphone | What happens |
| --- | --- | --- |
| Off | Off | All three ribbons continue flowing at the speed you choose. |
| On | Off | Sounds on the default output send warm ripples to the right. This is the default. |
| Off | On | Speech, claps or a nearby instrument send cool ripples to the right. |
| On | On | The two inputs shape the same ribbons independently. |

The microphone is off by default. The wallpaper analyzes sound locally while the animation runs. It never saves, transcribes or sends audio. Muting the input or clearing **Microphone** and applying the change releases the microphone. Plasma remembers your choices across logins.

## Fine-tune the motion

- **Mic sensitivity** ranges from 10% to 300%. Start at 100%. Lower it if room noise moves the waves, or raise it for quieter sounds. This setting leaves the system microphone volume alone.
- **Audio response** controls how strongly sound changes the waves and stars. It ranges from 10% to 200%. The default is 100%.
- **Motion speed** ranges from 0% to 300%. The default is 130%. At 130%, a crest takes about 16 seconds to cross a wide screen. Choose 0% for a still frame.
- **Pause behind maximized windows** is on by default. Pausing releases both audio inputs. Press **Meta+D** to peek at your desktop and resume the animation.

## Compatibility

Silk Waves needs KDE Plasma 6 with hardware-accelerated Qt Quick. It runs without a browser, video player or separate service. The audio features use Plasma Audio Volume (`plasma-pa`) with PulseAudio or PipeWire's PulseAudio compatibility service. If the native Spectrum module cannot load, the wallpaper tries the lightweight renderer. Without Plasma Audio Volume the ribbons still flow in silence.

If the waves stay quiet, check the default devices in Plasma's audio settings. Test the microphone by unchecking **Desktop audio**, checking **Microphone**, clicking **Apply** and clapping once with the desktop visible.

Tested on Plasma 6.6.4, Qt 6.10.2 and Wayland with AMD Radeon graphics. The microphone tests used a virtual input.

## Remove

Choose a different wallpaper and click **Apply**. Then run

```sh
kpackagetool6 --type Plasma/Wallpaper --remove org.audictorium.silkwaves
```

## Build from source

The `package` directory contains the lightweight wallpaper with compiled shaders. Run `node build.js` to rebuild its shaders with Node.js 22 or later and Qt 6 Shader Baker. Set `QSB` to the executable path if `qsb` is outside your search path.

For Spectrum, run `python3 spectrum/build.py`. The script builds a native library for your architecture, compiles the extra shaders and checks a temporary installation. See the [build requirements](spectrum/README.md). Install the resulting ZIP from `dist`.

For a lightweight preview, run `python3 preview.py` with PyQt6, FFmpeg and offscreen OpenGL. Use `--audio music.wav` and optionally `--mic voice.wav` to simulate the two inputs with local files. Both files are audible in the resulting video.

Run `python3 test_motion.py` to check both audio responses in the lightweight renderer. With NumPy installed, `python3 test_flow.py` measures horizontal travel and checks the loop boundary. Pass an extracted Spectrum package directory to test both renderers. The tests leave microphone and playback devices closed.

## License

Copyright 2026 Ramazan Yavuz. Released under the [MIT License](LICENSE). Provided as is, without warranty. You accept all risk from installing and using this software.
