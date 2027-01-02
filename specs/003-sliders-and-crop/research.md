# Research: Sliders and Crop (darktable 5.8)

## Verified darktable 5.8 action paths

- **Color Calibration (`iop/primaries/*`)**:
  - `iop/primaries/{red,green,blue} hue` (`base = 0`, `k = (20 * math.pi / 180) / 100`)
  - `iop/primaries/{red,green,blue} purity` (`base = 1`, `k = 0.5 / 100`)
- **Vibrance & Saturation (`iop/colorbalancergb/*`)**:
  - `iop/colorbalancergb/global vibrance` (`base = 0`, `k = 0.5 / 100`)
  - `iop/colorbalancergb/global saturation` (`base = 0`, `k = 0.5 / 100`)
- **White Balance (`iop/temperature/*`)**:
  - `iop/temperature/settings/as shot` (`"on"` / read `1.0` or `0.0`)
  - `iop/temperature/settings/from image area` (`"on"` / `"off"` / read `1.0` or `0.0`) — white balance eyedropper (`W`)
  - `iop/temperature/temperature`, `iop/temperature/tint` (`"value"`, `"set"`)
- **Crop & Orientation (`iop/crop/*`, `iop/flip/*`)**:
  - Interactive crop handles stay live on the photo when `iop/crop` has `show = "off"` and `focus = "on"`, so the dedicated Crop page replaces darktable's crop widget clutter cleanly.
  - `iop/crop/{left,right,top,bottom}` (`"value"`, `"set"`), `iop/crop` (`"reset"`), `iop/crop` (`"focus"`, `"on"`/`"off"`).
  - `iop/flip/rotate 90 degrees CCW`, `iop/flip/rotate 90 degrees CW`, `iop/flip/flip horizontally`, `iop/flip/flip vertically`.
- **Upright & Aspect (`iop/ashift/*`)**:
  - `iop/ashift/structure/auto` (finds lines; takes ~2s) followed by `iop/ashift/fit/vertical` or `iop/ashift/fit/both`.
  - `iop/ashift/structure/lines` (`"on"` / `"off"`) + `iop/ashift` (`"focus"`, `"on"`) for Guided Upright (`Shift+G`).
  - `iop/ashift/aspect adjust` (`"value"`, `"set"`) — returns `NaN` while `iop/ashift/lens model` is `generic` (`-1.0`); switching `iop/ashift/lens model` (`"selection"`, `"last"`) to `specific` (`-2.0`) enables it.
  - `iop/ashift/automatic cropping` (`"selection"`, `"first"` = `off`, `"next"` = `largest area`).
