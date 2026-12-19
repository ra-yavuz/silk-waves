"""Render the native Silk Waves artwork alone, with no desktop capture."""
import argparse
from array import array
import os
from pathlib import Path
import subprocess
import sys

os.environ["QT_QPA_PLATFORM"] = "offscreen"
os.environ["QT_QUICK_BACKEND"] = "rhi"
os.environ["QSG_RHI_BACKEND"] = "opengl"

from PyQt6.QtCore import QUrl
from PyQt6.QtGui import QGuiApplication, QImage
from PyQt6.QtQuick import QQuickView

root = Path(__file__).resolve().parent
out = root / "dist"
out.mkdir(exist_ok=True)
fps, seconds = 30, 12
width, height = 1920, 1080
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--audio", type=Path, help="Use the first 12 seconds of a local music file")
parser.add_argument("--mic", type=Path, help="Use a local file to simulate microphone input")
args = parser.parse_args()


def peaks(path):
    # Match Plasma's 25 Hz peak meter, independent of the video frame rate.
    if not path:
        return [0.0] * (seconds * 25)
    samples = array("f", subprocess.check_output([
        "ffmpeg", "-loglevel", "error", "-i", str(path.resolve(strict=True)),
        "-ac", "1", "-ar", "48000", "-af", "apad", "-t", str(seconds), "-f", "f32le", "pipe:1"]))
    return [max(map(abs, samples[i:i+1920])) for i in range(0, len(samples), 1920)]


music, voice = peaks(args.audio), peaks(args.mic)
tracks = [path for path in (args.audio, args.mic) if path]
audio_args = []
if tracks:
    for track in tracks:
        audio_args += ["-i", str(track.resolve())]
    if len(tracks) == 2:
        audio_args += ["-filter_complex", "[1:a][2:a]amix=inputs=2:normalize=0,"
                       "alimiter=limit=0.96:level=0:latency=1[mix]"]
    audio_args += ["-map", "0:v:0", "-map", "[mix]" if len(tracks) == 2 else "1:a:0",
                   "-t", str(seconds), "-c:a", "aac", "-b:a", "160k", "-map_metadata", "-1"]
filename = "silk-waves-music.mp4" if tracks else "silk-waves.mp4"
app = QGuiApplication(sys.argv)
view = QQuickView()
view.setResizeMode(QQuickView.ResizeMode.SizeRootObjectToView)
view.resize(width, height)
view.setInitialProperties({"animate": False})
view.setSource(QUrl.fromLocalFile(str(root / "package/contents/ui/SilkWaves.qml")))
scene = view.rootObject()
if not scene:
    raise SystemExit("Could not load SilkWaves.qml")
view.show()
app.processEvents()
encoder = subprocess.Popen([
    "ffmpeg", "-loglevel", "error", "-y", "-f", "rawvideo", "-s", f"{width}x{height}",
    "-pix_fmt", "rgb24", "-framerate", str(fps), "-i", "pipe:0", *audio_args, "-c:v", "libx264",
    "-crf", "15", "-threads", "6", "-pix_fmt", "yuv420p", "-movflags", "+faststart",
    str(out / filename)], stdin=subprocess.PIPE)
try:
    for i in range(fps * seconds):
        if i:
            index = max(0, i * 25 // fps - 1)
            scene.advance(1000 / fps, music[index], voice[index])
        app.processEvents()
        frame = view.grabWindow().convertToFormat(QImage.Format.Format_RGB888)
        if frame.sizeInBytes() != width * height * 3:
            raise RuntimeError("Invalid frame")
        if not tracks and i == 0 and not frame.save(str(out / "silk-waves.png")):
            raise RuntimeError("Unable to write preview")
        encoder.stdin.write(frame.constBits().asstring(frame.sizeInBytes()))
finally:
    encoder.stdin.close()
    if encoder.wait():
        raise RuntimeError("Unable to encode preview")
