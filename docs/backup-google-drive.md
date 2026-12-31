# Backing up photos and config to Google Drive

Google Drive for desktop is installed and mounted as `G:`.

## Photos: mirror a local folder (recommended)

1. Click the Drive icon in the system tray, then **⚙ → Preferences → My Computer → Add folder**.
2. Pick the photo folder and choose **Sync with Google Drive**.

The photos stay on the local disk, so darktable stays fast, and Drive uploads every new or changed file.

- **Edits:** darktable stores each photo's edits in a `.xmp` sidecar next to the image (`write_sidecar_files=on import`). They sync along with the photos, so the backup includes the edits. A photo plus its `.xmp` can be re-imported anywhere.
- **Don't edit from `G:\My Drive`:** files there stream on demand, so darktable has to download each photo when it opens it (11 to 16 s measured), and can freeze meanwhile. If the photos have to stay there, right-click the folder in File Explorer and choose **Offline access → Available offline**.
- **Sync isn't versioned:** deleting a photo locally deletes it from Drive too. Drive keeps deleted files in its trash for 30 days.
- **Space:** a free account has 15 GB, shared with Gmail. Raw files are often 25–60 MB each, so you'll probably need a Google One plan.

## darktable config and library

Don't put the live config folder (`%LOCALAPPDATA%\darktable`) on Drive. Syncing `library.db` or `data.db` while darktable has them open can corrupt them. Copy the folder to Drive while darktable is closed instead.

What's worth keeping:

- `darktablerc`, `darktablerc-common`, `shortcutsrc`: settings and shortcuts
- `data.db`: presets, styles and module-group layouts
- `library.db`: the catalog: ratings, tags, collections, history
- `library.db-snp-*` / `data.db-snp-*`: darktable's own weekly snapshots (`database/create_snapshot=once a week`, `database/keep_snapshots=10`)

This repo already holds the settings needed to rebuild the setup (`scripts/apply.py`), so only the two databases really need backing up.

Not set up yet: an automatic weekly copy of the config folder to `G:\My Drive\darktable-config`, run only while darktable is closed.
