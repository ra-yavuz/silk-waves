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
    center = difference(first, second, 5 * unit, 2 * unit)
    edges = difference(first, second, 0, unit) + difference(first, second, 11 * unit, unit)
    return center, edges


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
for playback, microphone, outward in [(0.6, 0.0, True), (0.0, 0.04, False)]:
    early, late = pulse(playback, microphone)
    center, edges = regions(idle, early)
    assert center > 1.5 * edges if outward else edges > 1.5 * center
    center, edges = regions(idle, late)
    assert edges > 1.5 * center if outward else center > 1.5 * edges
    if outward:
        music_only = early

together, _ = pulse(0.6, 0.04)
center, edges = regions(music_only, together)
assert edges > 1.5 * center, "Loud playback masked the quieter microphone"
assert pulse(0.0, 0.002) == (idle, idle), "Quiet background noise triggered a ripple"
print("Verified outward playback, inward microphone motion, simultaneous input and silence.")
