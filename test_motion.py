"""Check travel direction in rendered frames with no connection to audio devices."""
import os
from pathlib import Path

os.environ["QT_QPA_PLATFORM"] = "offscreen"
os.environ["QT_QUICK_BACKEND"] = "rhi"
os.environ["QSG_RHI_BACKEND"] = "opengl"

from PyQt6.QtCore import QUrl
from PyQt6.QtGui import QGuiApplication, QImage
from PyQt6.QtQuick import QQuickView


app = QGuiApplication([])
view = QQuickView()
view.setResizeMode(QQuickView.ResizeMode.SizeRootObjectToView)
view.resize(960, 600)
# Freeze only the background so we can measure the motion due to sound.
view.setInitialProperties({"animate": False, "speed": 0.0, "strength": 1.6, "micSensitivity": 2.0})
view.setSource(QUrl.fromLocalFile(str(Path(__file__).resolve().parent / "package/contents/ui/SilkWaves.qml")))
scene = view.rootObject()
assert scene
view.show()


def frame():
    app.processEvents()
    return view.grabWindow().convertToFormat(QImage.Format.Format_RGB888)


def difference(first, second, x, width):
    def pixels(image):
        section = image.copy(x, 0, width, image.height())
        return section.constBits().asstring(section.sizeInBytes())
    return sum(abs(a - b) for a, b in zip(pixels(first), pixels(second)))


def regions(first, second):
    unit = first.width() // 12
    return (difference(first, second, 0, 2 * unit),
            difference(first, second, 10 * unit, 2 * unit))


def pulse(music, mic):
    for i in range(1, 61):
        scene.advance(40.0, music if i <= 2 else 0.0, mic if i <= 2 else 0.0)
        if i == 3:
            start = frame()
        if i == 14:
            end = frame()
    assert frame() == idle, "The ripple did not settle"
    return start, end


idle = frame()
for playback, microphone in [(0.6, 0.0), (0.0, 0.04)]:
    early, late = pulse(playback, microphone)
    left, right = regions(idle, early)
    assert left > 1.5 * right, (left, right)
    left, right = regions(idle, late)
    assert right > 1.5 * left, (left, right)
    if playback:
        music_only = early

together, _ = pulse(0.6, 0.04)
left, right = regions(music_only, together)
assert left > 1.5 * right, "Loud playback masked the quieter microphone"
assert pulse(0.0, 0.002) == (idle, idle), "Quiet background noise triggered a ripple"
print("Verified left-to-right playback and microphone motion, simultaneous input and silence.")
