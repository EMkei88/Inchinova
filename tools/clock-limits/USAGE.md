# Clock Limits — Thermal / Stability Caps for Long Local Runs

Long inference runs on a desktop-class GPU/CPU system can be limited by
thermals rather than by compute. These utilities cap clocks to a stable,
reproducible operating point. They are **operational tools**, not engine
code — the engine itself lives under `src/` when it is published.

## GPU (NVIDIA)

```bash
sudo nvidia-smi -lgc 300,2000   # lock GPU clock to 300–2000 MHz
nvidia-smi -q -d CLOCK          # verify
sudo nvidia-smi -lgc            # reset (remove the lock)
```

The lock persists until reboot or reset. It requires root and the NVIDIA
driver. Memory clock (`-lmc`) is left untouched.

## CPU (`limit_cpu_freq_safe.sh`)

Caps the maximum frequency of every `cpufreq` policy to a percentage of
its hardware maximum:

```bash
sudo ./limit_cpu_freq_safe.sh -90        # cap at 90% of cpuinfo_max_freq
./limit_cpu_freq_safe.sh -90 --dry-run   # preview only (no root, no writes)
sudo ./limit_cpu_freq_safe.sh --restore  # back to cpuinfo_max_freq
```

Safety properties:

- **Never raises an existing lower limit** in percent mode — if a policy
  is already capped below the requested value, it is left alone.
- Values are clamped to the hardware minimum (`cpuinfo_min_freq`).
- Every write is **read back and verified**; a read-back above the
  requested value is reported as a failure (exit code 1).
- `--dry-run` shows what would change without touching sysfs.

Requirements: Linux with `cpufreq` policies under
`/sys/devices/system/cpu/cpufreq/`, root for actual changes. The script
is POSIX `sh` and has no dependencies.

## Notes

- 90% / 2000 MHz are the values used on our DGX SPARK GB10 node; they are
  examples, not requirements. Pick values that are stable on your hardware.
- Clock caps change absolute performance numbers. When reporting
  measurements, state the clock conditions (GPU lock range, CPU cap) —
  ratios between arms measured under the same cap are the primary signal.
