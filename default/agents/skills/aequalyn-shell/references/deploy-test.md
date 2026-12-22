# Deploy Test — Aequalyn skill reference

## Deploy after editing

1. Copy changed shell files to the live config dir
   (`~/.config/quickshell{,-niri,-labwc}/…`), scripts to `~/.local/bin/`,
   compositor snippets to `~/.config/{niri,hypr,labwc}/…` where applicable.
2. Re-run the owning generator if settings/rendering changed
   (`aequalyn-niri-apply`, `aequalyn-niri-rules set …`, `aequalyn-labwc-apply`,
   `hyprctl reload`), then `aequalyn-watchdog restart shell`.
3. On other machines this all happens via `aequalyn-update` (needs sudo for
   `/usr/share/aequalyn` + `/usr/local/bin`); settings are backed up first,
   `migrations/*.sh` run once in name order.
## Testing

```sh
for v in hyprland niri labwc; do timeout 8 qs -p "variants/$v/shell.qml"; done
for t in tests/*.test.js; do node "$t"; done          # in aequalyn-shell
python3 tests/test_niri_config.py    # in an aequalyn checkout (dev machines); niri KDL generation
python3 common/i18n/build.py                          # after table edits
niri validate -c ~/.config/niri/config.kdl            # after KDL changes
grim out.png                                          # screenshot layout changes
```
Fault injection: `aequalyn-watchdog test <id> leak|hang|crash`.
## References

- Repos: github.com/Aequalyn/{aequalyn, aequalyn-shell, aequalyn-installer,
  aequalyn-pkgs, aequalyn-market, aequalyn-themes}
- Docs in-tree: `PORTING.md`, `PLUGINS.md`, `THEMES.md`, `SECURITY.md`,
  `Customisation.md`, `LABWC-PORT.md`
- Upstream: Hyprland wiki (wiki.hypr.land) + Lua API
  (alejandrominaya.github.io/hyprland-lua-docs), niri wiki
  (github.com/YaLTeR/niri/wiki — check the version note: newest pages may
  describe unreleased features; validate against the installed `niri`),
  labwc docs (labwc.github.io, incl. `labwc-config(5)`), Quickshell docs
  (quickshell.org), Qt QML reference (doc.qt.io/qt-6/qmlreference.html).
