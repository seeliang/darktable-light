# Data Model: Lightroom Layout

No photo data is stored or changed.

## Panel rule

| Field | Meaning |
|---|---|
| view | Library or Edit |
| panel | darktable's internal panel name |
| state | shown, folded or hidden |
| position | order in the column; negative = other side |
| lightroom | the Lightroom panel it stands for, or the reason to keep it |

- One rule per view and panel. Rules live in `config/layout.conf`; the installer and `layout.lua` both read them.
- Every shown or folded panel must have a `lightroom` value (constitution, Principle II).

## Layout state

`lightroom` (default) or `everything`, one per view, kept in darktable's settings.

- `lightroom` to `everything`: hidden panels are shown. Order doesn't change.
- `everything` to `lightroom`: only panels in the hidden list are hidden again. A panel the user hid by hand stays hidden.

## Tool state

`none`, `crop`, `remove`, `masking` or `geometry`. Not saved. Opening a tool remembers which sections were open. It returns to `none`, and the sections reopen, when the tool is pressed again, another photo opens, or Edit is left.
