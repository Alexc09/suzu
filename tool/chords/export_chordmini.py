# /// script
# requires-python = ">=3.12"
# dependencies = ["torch==2.9.1", "numpy", "pyyaml", "onnx", "onnxruntime", "librosa", "mir_eval", "scikit-learn", "matplotlib", "seaborn", "soundfile", "tqdm"]
# ///
"""export_chordmini.py <ChordMini checkout> <out.onnx>: 108 feature frames in, 170 scores for each out."""
import sys
from pathlib import Path

import numpy as np
import onnxruntime
import torch
import yaml

repo, out = Path(sys.argv[1]), sys.argv[2]
sys.path.insert(0, str(repo))
from src.models.btc_model import BTC_model  # noqa: E402

allowed = [(np._core.multiarray.scalar, "numpy.core.multiarray.scalar"), np.dtype, np.dtypes.Float64DType, np.dtypes.Float32DType]
with torch.serialization.safe_globals(allowed):
    checkpoint = torch.load(repo / "checkpoints/btc_model_best.pth", map_location="cpu", weights_only=True)
model = BTC_model(yaml.safe_load(open(repo / "config/ChordMini.yaml"))["model"])
model.load_state_dict(checkpoint.get("model_state_dict", checkpoint.get("model")), strict=True)
model.eval()
norm = checkpoint.get("normalization", checkpoint)
print("mean and std, as in FastChords.kt:", float(norm["mean"]), float(norm["std"]))

window = torch.randn(1, 108, 144, generator=torch.Generator().manual_seed(1))
with torch.no_grad():
    torch.onnx.export(model, window, out, input_names=["cqt"], output_names=["logits"], opset_version=17, dynamo=False)
    expected = model(window).numpy()
scores = onnxruntime.InferenceSession(out).run(None, {"cqt": window.numpy()})[0]
difference = float(np.abs(scores - expected).max())
print("largest difference between ONNX and PyTorch:", difference)
assert difference < 1e-3
