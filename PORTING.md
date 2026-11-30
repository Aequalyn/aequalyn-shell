# Porting between the Hyprland and niri variants

The two trees in `variants/hyprland/` and `variants/niri/` are **authored
separately**. There is no patch step and no shared QML/JS that branches on the
compositor. That is deliberate: the compositors differ too much for one codepath.

## Rule

A change to a compositor-facing file must land in **both** variants, or be
explicitly marked unsupported in the other variant's `theme-contract.json`.

## Checklist when adding or changing a feature

1. Decide which tree owns it:
   - calls `hyprctl`, `Quickshell.Hyprland`, writes Lua/hypr config → Hyprland only.
   - calls `niri msg`, reads `$NIRI_SOCKET`, writes KDL → niri only.
   - pure data/formatting/geometry with no compositor API → `common/` (or duplicated
     into both variant trees if it needs config-root-relative URLs).
2. Add the file to the owning variant tree(s), not to the repository root.
3. If a shared `user.json` key is involved, add it to each variant's
   `theme-contract.json` under `accepts` (with its type/range) or `rejects`
   (with the reason). A key in neither is dropped with a warning.
4. If the feature needs a generated compositor snippet, add it to that variant's
   `generates` list so it is validated and rolled back by `aequalyn-theme-resolve`.
5. Update the variant's `manifests/variant.json` capabilities if users can see it.
6. Run the checks in both trees:
   ```sh
   for v in hyprland niri; do timeout 8 qs -p "variants/$v/shell.qml"; done
   node tests/*.test.js
   ```
7. Open a PR that names both trees, or states clearly why only one changed.

## Never do this

- Do not add `patch.py` or any other patch/overlay generator. A variant is source.
- Do not add `if compositor === "niri"` inside a variant file — the tree already
  *is* that compositor. Only the shared supervisor and resolver may detect runners.
- Do not import from the other variant's tree (`import "../../variants/..."`).
- Do not put compositor API calls in `common/`.

## Drift

CI reports files that exist in both trees and how far they differ. A growing diff
is expected for compositor-specific implementations; an unexpected one means a
feature was ported to only one side.

## labwc

A third variant (`variants/labwc/`) follows the same rules. See `LABWC-PORT.md`.
