# AMD GPU (OpenCL) on Windows

This is one computer's setup, not part of a normal install. With another AMD card, only `opencl=TRUE` and `clplatform_amdacceleratedparallelprocessing=true` in `darktablerc` apply.

**Goal:** darktable runs all processing on the RX 9060 XT and leaves the RX 6600 XT alone. The 6600 XT drives the 4K display and uses an older AMD driver branch.

Apply with `scripts/apply.py --only gpu` (settings: `config/gpu-9060xt.conf`).

## Symptom

`darktablerc` had `opencl=FALSE`, and everything ran on the CPU.

## Cause

1. **AMD is off by default.** darktable ships with `clplatform_amdacceleratedparallelprocessing=false` in its default `darktablerc`, because AMD's OpenCL drivers on Windows have been unreliable in the past. darktable therefore found 0 devices and turned OpenCL off.
2. **The platform appears twice.** Each card uses a different AMD driver package, and each package registers its own `amdocl64.dll` under its display-adapter registry key. So there are two platforms named "AMD Accelerated Parallel Processing", and darktable logs `WARNING possibly a multiple platform problem`. It doesn't matter in practice: with the platform enabled, darktable finds both cards.

| darktable device | Card | Driver | Memory |
|---|---|---|---|
| `gfx1032` | RX 6600 XT | AMD-APP 3652.0 | 8 GB |
| `gfx1200` | RX 9060 XT | AMD-APP 3686.0 | 16 GB |

## Fix

| Setting | Value | Why |
|---|---|---|
| `clplatform_amdacceleratedparallelprocessing` | `true` | enable AMD OpenCL |
| `opencl` | `TRUE` | Preferences → processing → activate OpenCL |
| `cldevice_v7_amdacceleratedparallelprocessinggfx1032` | `... device:off ...` | don't use the 6600 XT |
| `cldevice_v7_amdacceleratedparallelprocessinggfx1200` | `... device:on ...` | use the 9060 XT |
| `opencl_scheduling_profile` | `very fast GPU` | run every pixelpipe on the one GPU, one after another |
| `opencl_device_priority` | `+*/+*/+*/+*/+*` | image / preview / export / thumbnails / preview2, GPU mandatory (no CPU fallback) |

If you want darktable to use both cards (9060 XT for the main image, 6600 XT for the preview): set the gfx1032 device back to `device:on` and choose the `multiple GPUs` profile in Preferences → processing.

## Testing without touching the real config

`darktable-cltest.exe` prints darktable's OpenCL detection. darktable holds the database lock while it's open, so give the test its own config folder and an in-memory library. The tool doesn't exit by itself after printing, so wrap it in a timeout.

From WSL (run the exe from its own folder):

```sh
mkdir -p /mnt/c/Users/<you>/AppData/Local/Temp/dt-cltest
cd /mnt/i/darktable/bin
timeout 300 ./darktable-cltest.exe --configdir 'C:\Users\<you>\AppData\Local\Temp\dt-cltest' \
  --library :memory: > /tmp/cltest.txt 2>&1
grep -E 'opencl_init|DEVICE:|disabled|priorit|FINALLY' /tmp/cltest.txt
```

Then edit `darktablerc` in the test folder and run the test again to try different settings.

The first run compiles the kernels, which took about 30 s per card. They're cached in `%LOCALAPPDATA%\Microsoft\Windows\INetCache\darktable` and load in about 0.1 s after that.

Result with `config/gpu-9060xt.conf`:

```
DEVICE: 0: 'gfx1032'   *** marked as disabled ***
DEVICE: 1: 'gfx1200'   KERNEL LOADING TIME: 0.1193 sec
[opencl_init] FINALLY: opencl PREFERENCE=YES is AVAILABLE and ENABLED
[opencl_init] opencl_scheduling_profile: 'very fast GPU'
image preview export thumbs preview2 -> device 0 (gfx1200), mandatory YES
```

## After an AMD driver update

- The `cldevice_v7_...gfx1200` keys don't include the driver version, so they still apply.
- The `opencl_checksum` changes. darktable then re-applies the scheduling profile, which is still `very fast GPU`.
- If OpenCL drops back to off, run the test above and check that the `gfx1200` device is still listed.

## Windows GPU timeout (TDR)

Long OpenCL jobs, such as big exports or AI denoise, can hit Windows' 2-second GPU timeout and reset the driver. On this machine `TdrDelay` / `TdrDdiDelay` are already set to 60 (`HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers`), originally for LM Studio.
