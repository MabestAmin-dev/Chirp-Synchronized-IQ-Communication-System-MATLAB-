
Key features:
- **Configurable parameters** – sample rate, interpolation factor, carrier band, filter orders, chirp length.
- **Zero-phase filtering** (`filtfilt`) for no group delay in RX filtering.
- **Preamble-based synchronization** using a linear chirp for time and amplitude estimation.
- **Helper demos** for visualizing time/frequency effects of upsampling, filtering, and modulation.

---

| File | Purpose |
|------|---------|
| `sender.m` | Takes baseband I/Q, upsamples, LP-filters, modulates to passband, prepends chirp preamble. |
| `receiver.m` | Bandpass filters, detects preamble, estimates delay & amplitude, demodulates to baseband. |
| `channel.m` | Simple channel model with configurable gain, delay, and trailing zeros. |
| `channel.m` | End-to-end example: load audio I/Q, send through channel, recover, measure SNR. |
| `upsample_filter_modulate_demo.m` | Standalone tutorial: upsampling, LPF, modulation in time & frequency domains. |
| `Givenchannel.m` | Provided lab channel model (not modified here). |
| `xI.wav`, `xQ.wav` | Example baseband I/Q signals for testing. |

---

## ⚙️ Requirements

- MATLAB R2021b or later (older versions may work)
- Signal Processing Toolbox (for `fir1`, `filtfilt`, `chirp`)
- Example `.wav` files for `xI`, `xQ`, or any mono signals

---

## 🚀 Quickstart

1. **Clone or download** this repository.
2. Make sure `xI.wav` and `xQ.wav` are in the same folder.
3. Run the full modem demo