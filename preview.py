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
args = parser.parse_args()
audio_args = ["-an"]
filename = "silk-waves.mp4"
if args.audio:
    track = str(args.audio.resolve(strict=True))
    # Match Plasma's 25 Hz peak meter, independent of the video frame rate.
    samples = array("f", subprocess.check_output([
        "ffmpeg", "-loglevel", "error", "-i", track, "-ac", "1", "-ar", "48000",
        "-af", "apad", "-t", str(seconds), "-f", "f32le", "pipe:1"]))
    peaks = [max(map(abs, samples[i:i+1920])) for i in range(0, len(samples), 1920)]
    audio_args = ["-i", track, "-map", "0:v:0", "-map", "1:a:0", "-t", str(seconds),
                  "-c:a", "aac", "-b:a", "160k", "-map_metadata", "-1"]
    filename = "silk-waves-music.mp4"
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
            scene.advance(1000 / fps, peaks[i * 25 // fps] if args.audio else 0.0)
        app.processEvents()
        frame = view.grabWindow().convertToFormat(QImage.Format.Format_RGB888)
        if frame.sizeInBytes() != width * height * 3:
            raise RuntimeError("Invalid frame")
        if not args.audio and i == 0 and not frame.save(str(out / "silk-waves.png")):
            raise RuntimeError("Unable to write preview")
        encoder.stdin.write(frame.constBits().asstring(frame.sizeInBytes()))
finally:
    encoder.stdin.close()
    if encoder.wait():
        raise RuntimeError("Unable to encode preview")
