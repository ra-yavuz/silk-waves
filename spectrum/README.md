# Silk Waves 1.6.0 for KDE Plasma 6

This spectrum build by Ramazan Yavuz gives each of the three ribbons 73 overlapping frequency bands. Low notes fold the ribbons together, high notes scatter sparks, and speech opens a cool arc of light. The ribbons travel from left to right at slightly different speeds, even in silence. At 130% speed, a crest crosses a wide screen in roughly 16 seconds.

Use **React to** in Plasma wallpaper settings to choose desktop audio, microphone, both or neither. The microphone starts off on a fresh installation. **Mic sensitivity** adjusts the microphone response. **Audio response** adjusts both sources. **Motion speed** at zero stops animation and audio analysis.

The native module reads the default output monitor during playback and the default input when enabled. It analyzes short windows of sound in memory using the local PulseAudio interface, including PipeWire's compatibility service. It does not save, transcribe or transmit audio. Muting a device releases its stream. Pausing the wallpaper releases both. If the native QML module cannot load, the bundled lightweight renderer uses Plasma volume meters instead.

## Local build

This package includes a native library. Build it for the machine running Plasma. Run `python3 build.py` from the spectrum folder with a C++17 compiler, the Qt 6 base and declarative headers, Qt's moc and Shader Baker, PulseAudio headers and Node.js 22 or later. Set `QSB` to the shader baker executable when it is outside the search path. Set `DEVROOT` to the prefix containing the development headers if needed. The script tests a temporary installation and prints the ZIP path. Upgrade with `kpackagetool6 --type Plasma/Wallpaper --upgrade` followed by the ZIP path. Reload Plasma or sign out and back in after upgrading.

MIT license. Provided as is, without warranty. You accept all risk from installing and using this software.
