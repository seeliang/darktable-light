# UI Contract: Lightroom Layout

## Files and settings

| Item | Contract |
|---|---|
| `config/layout.conf` | `view/panel = state, position, Lightroom name`, one per line, `#` for comments; states `open`, `folded`, `hidden` |
| `scripts/apply.py --only layout` | writes the rules; backs up first; safe to run twice |
| `lua/lightroom/layout.lua` | adds the switch; needs no other plugin |

## Actions that can get a shortcut

| Action | Result |
|---|---|
| `lua/lightroom show all panels` | switches the open view between `lightroom` and `everything`, and says which one is on |
| `lua/lightroom tool crop`, `remove`, `masking`, `geometry` | opens the tool in Edit; pressed again, closes it |
| `lua/lightroom section 1` to `6` | opens Light, Color, Effects, Detail, Optics, Geometry |

## Behavior

- Outside Edit, tool and section actions do nothing and show no error.
- If a panel or module is missing, the action shows one message naming it, and the rest still works.
- Existing section names in the user's settings (`basic`, `tone`, `hsl`, `grade`, `detail`, `lens`, `effects`, `calib`) are mapped to the new ones.
