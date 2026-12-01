import tempfile
from pathlib import Path

import numpy as np
from pylibCZIrw import czi

pixels = np.arange(256, dtype=np.uint16).reshape(16, 16, 1)
with tempfile.TemporaryDirectory() as directory:
    filename = str(Path(directory) / "roundtrip.czi")
    with czi.create_czi(filename) as writer:
        writer.write(pixels, plane={"C": 0, "Z": 0, "T": 0})
    with czi.open_czi(filename) as reader:
        actual = reader.read(plane={"C": 0, "Z": 0, "T": 0})
    np.testing.assert_array_equal(actual, pixels)
