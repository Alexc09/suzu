# /// script
# requires-python = ">=3.12"
# dependencies = ["torch==2.9.1", "numpy", "scipy", "numba", "safetensors", "mir_eval", "onnx", "onnxruntime"]
# ///
"""export_tsumugi.py <Tsumugi-Chords checkout> <model folder> <out folder>

Writes tsumugi-chords.onnx (10 s of stereo sound at 25,600 Hz, beats and keys in; probabilities for 250 frames out)
and tsumugi-tables.bin (the decoder's tables, read by TsumugiTables.kt)."""
import json
import sys
from pathlib import Path

import numpy as np
import onnxruntime
import torch
import torch.nn.functional as F

repo, weights, out = map(Path, sys.argv[1:4])
sys.path.insert(0, str(repo))
from tsumugi_chords import semi_crf  # noqa: E402
from tsumugi_chords.decode import bigram  # noqa: E402
from tsumugi_chords.note_chords import BEAT_FEATURES, KEY_FEATURES, load_note_chords  # noqa: E402
from tsumugi_chords.theory import QUALITIES, chord_tone_templates  # noqa: E402

SECONDS, RATE, FRAME_RATE = 10, 25_600, 25
torch.set_grad_enabled(False)


class RealFrontend(torch.nn.Module):
    """NoteFrontend without complex numbers, which ONNX does not have: each octave's STFT and kernel are one
    convolution with the kernel's real and one with its imaginary part."""

    def __init__(self, frontend):
        super().__init__()
        self.hcqt, self.config = frontend.hcqt, frontend.config
        cqt = self.hcqt.cqt
        for i, size in enumerate(cqt.fft_sizes):
            kernel = getattr(cqt, f"kernel_{i}").to(torch.complex128)  # [bins, size / 2 + 1]
            turns = torch.outer(torch.arange(size // 2 + 1), torch.arange(size)).to(torch.float64) % size / size
            filters = kernel @ torch.polar(torch.ones_like(turns), -2 * torch.pi * turns) * getattr(cqt, f"window_{i}").double()
            self.register_buffer(f"filters_{i}", torch.cat((filters.real, filters.imag)).float()[:, None])

    def bins(self, x):
        """[2, samples] -> the real and the imaginary parts, each [2, bins, frames], low bins first."""
        cqt = self.hcqt.cqt
        frames = int(x.shape[-1]) // cqt.hop
        x, real, imaginary = x[:, None], [], []
        for i, size in enumerate(cqt.fft_sizes):
            c = F.conv1d(F.pad(x, (size // 2, size // 2), mode="reflect"), getattr(self, f"filters_{i}"), stride=cqt.hop // 2**i)
            re, im = c[..., :frames].chunk(2, 1)
            real.append(re)
            imaginary.append(im)
            if i < cqt.octaves - 1:
                x = F.conv1d(x, cqt.fir, stride=2, padding=int(cqt.fir.shape[-1]) // 2)
        return torch.cat(real[::-1], 1), torch.cat(imaginary[::-1], 1)

    def forward(self, wave):  # [1, 2, samples]
        h, c = self.hcqt, self.config
        assert c.phase and c.stereo and wave.shape[:2] == (1, 2)
        re, im = self.bins(wave[0])
        size = lambda a, b: torch.sqrt(a * a + b * b)  # noqa: E731
        large = F.pad(size(re, im), (0, 0, 0, h.large - h.actual))
        spec = large[:, h.lower] + h.alpha * (large[:, h.upper] - large[:, h.lower])  # [2, harmonics, bins, frames]
        parts = [h.normalise(spec.flatten(0, 1)[None], None)]
        re, im = re[:, : c.bins], im[:, : c.bins]
        turn_re = re[..., 1:] * re[..., :-1] + im[..., 1:] * im[..., :-1]
        turn_im = im[..., 1:] * re[..., :-1] - re[..., 1:] * im[..., :-1]
        # ONNX has no atan2; torch exports it as atan(y / x), which is not a number for 0 / 0, so in silence.
        turn_re = torch.where((turn_re == 0) & (turn_im == 0), torch.ones_like(turn_re), turn_re)
        onset = torch.atan2(turn_im.abs(), turn_re) * size(re, im)[..., 1:]
        parts.append(h.normalise(F.pad(onset, (1, 0))[None], None))
        cross_re, cross_im = re[0] * re[1] + im[0] * im[1], im[0] * re[1] - re[0] * im[1]
        energy = size(cross_re, cross_im)
        weight = torch.log1p(energy / energy.mean().clamp_min(1e-12)).clamp(max=4.0) / 4.0
        left, right = size(re[0], im[0]), size(re[1], im[1])
        floor = 1e-2 * (left + right).mean().clamp_min(1e-12)
        level = (torch.log((left + floor) / (right + floor)).clamp(-3.0, 3.0) / 3.0) * (weight > 0)
        energy = energy.clamp_min(1e-12)
        cues = torch.stack((cross_im / energy * weight, cross_re / energy * weight, level))[None]
        return torch.cat((*parts, cues.transpose(-1, -2)), 1)


class Probabilities(torch.nn.Module):
    def __init__(self, net):
        super().__init__()
        self.net = net

    def forward(self, sound, beats, keys):
        o = self.net(sound, beats, keys)
        return o["detail"].softmax(-1), o["bass"].softmax(-1), o["chord_boundary"].sigmoid()


config = json.loads((weights / "config.json").read_text())["chord_tracker"]
net = load_note_chords(weights / config["model"])
model = Probabilities(net).eval()

# Chords that change every second, different left and right, with a little noise; the first two seconds are silent.
rng = np.random.default_rng(1)
t = np.arange(SECONDS * RATE) / RATE
roots = 110 * 2 ** (np.array([0, 5, 7, 3, 8, 10, 2, 0, 5, 7])[t.astype(int)] / 12)
notes = [np.sin(2 * np.pi * np.cumsum(roots * k) / RATE) * np.exp(-2 * (t % 1)) for k in (1, 2, 2.52, 3)]
sound = np.stack((notes[0] + notes[1] + 0.3 * notes[2], notes[0] + notes[3] + 0.5 * notes[2])) * 0.1 + rng.normal(0, 1e-3, (2, len(t)))
sound[:, : 2 * RATE] = 0
frames = SECONDS * FRAME_RATE
example = (torch.from_numpy(sound.astype(np.float32))[None], torch.rand(1, frames, BEAT_FEATURES), torch.rand(1, frames, KEY_FEATURES))
original = net.notes.frontend
spectrum, expected = original(example[0]), model(*example)
net.notes.frontend = RealFrontend(original)
print("spectrum: largest difference from the original", float((net.notes.frontend(example[0]) - spectrum).abs().max()))
path = out / "tsumugi-chords.onnx"
torch.onnx.export(model, example, str(path), input_names=["sound", "beats", "keys"], output_names=["detail", "bass", "boundary"],
                  opset_version=17, dynamo=False)
session = onnxruntime.InferenceSession(str(path), providers=["CPUExecutionProvider"])
got = session.run(None, {n: x.numpy() for n, x in zip(("sound", "beats", "keys"), example)})
differences = [float(np.abs(a - b.numpy()).max()) for a, b in zip(got, expected)]
print("probabilities: largest differences between ONNX Runtime and the original", differences)
assert max(differences) < 1e-3

# The decoder's settings are constants in the app; this stops when a new version of the model has others.
assert config["decoding"] == dict(gamma_dur=2.0, gamma_pos=1.0, lam=1.0, max_beats=8.0, long_beats=4.0, nct_penalty=8.0)
tables = semi_crf.tables_from_counts(dict(np.load(weights / config["tables"])))
tones = chord_tone_templates().reshape(len(QUALITIES), 12, 12)[:, 0]  # the notes of each quality on C
parts = [bigram(weights / config["bigram"]), tables["dur_chord"], tables["dur_bass"], tables["pos_chord"], tables["pos_bass"],
         tables["bass_interval"], tones]
print("tables:", [p.shape for p in parts])
(out / "tsumugi-tables.bin").write_bytes(b"".join(p.astype("<f4").tobytes() for p in parts))
