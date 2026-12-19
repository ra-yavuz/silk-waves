"""Measure horizontal travel in rendered frames without opening audio devices."""
from pathlib import Path
import os
import sys

os.environ.update(QT_QPA_PLATFORM="offscreen", QT_QUICK_BACKEND="rhi", QSG_RHI_BACKEND="opengl")

import numpy as np
from PyQt6.QtCore import QUrl
from PyQt6.QtGui import QGuiApplication, QImage
from PyQt6.QtQuick import QQuickView

width = 960
app = QGuiApplication([])
package = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else Path(__file__).resolve().parent / "package"
ui = package / "contents/ui"


def frame(phase):
    scene.setProperty("phase", float(phase))
    app.processEvents()
    image = view.grabWindow().convertToFormat(QImage.Format.Format_RGB888)
    assert image.width() == width
    raw = image.constBits().asstring(image.sizeInBytes())
    rgb = np.frombuffer(raw, dtype=np.uint8).reshape(image.height(), width, 3)
    # Exclude the dim star field from the correlation.
    return np.maximum(rgb.max(axis=2).astype(float) - 90, 0)


def displacement(first, second):
    # Ignore the edges, where new crests enter and old ones leave.
    center = first[:, 60:-60]
    return max(range(-38, 39), key=lambda dx: np.sum(center * second[:, 60 + dx:width - 60 + dx]))


layers = ["SilkWaves", "SpectrumScene"] if (ui / "LiveWaves.qml").is_file() else ["SilkWaves"]
for layer in layers:
    view = QQuickView()
    view.setResizeMode(QQuickView.ResizeMode.SizeRootObjectToView)
    view.resize(width, 600)
    view.setInitialProperties({"animate": False, "audioEnabled": False, "microphoneEnabled": False})
    view.setSource(QUrl.fromLocalFile(str(ui / (layer + ".qml"))))
    scene = view.rootObject()
    assert scene
    view.show()
    # Sample 300 ms at the default 130% speed, including the phase wrap.
    step = 0.00026 * 1.30 * 300
    phases = (0, .8, 1.6, 2.4, 3.2, 4., 4.8, 5.6, 22.7, 62.8, 99.95)
    shifts = [displacement(frame(p), frame(p + step)) for p in phases]
    assert min(shifts) > 6 and max(shifts) < 32, shifts
    before, at, after = frame(99.999), frame(100.), frame(100.001)
    assert np.mean(abs(before - at)) < 1.5 * np.mean(abs(after - at)) + .2
    print(layer, "pixels to the right per 300 ms", shifts)
    view.close()
