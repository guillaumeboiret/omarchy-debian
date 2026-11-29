# Local Hyprland build

Debian's Hyprland 0.55.2 (`0.55.2+ds-1~bpo13+1`) rebuilt with the two `local-*.patch` files in this directory, as `0.55.2+ds-1~bpo13+1+local2`.

## Clip sliding workspaces

Hyprland 0.55.2 (Debian `0.55.2+ds-1~bpo13+1`) draws every window of a sliding workspace at its position plus the slide offset, with no clip to that workspace's own area of the monitor. On a scrolling workspace, the columns that sit off-screen then slide in over the neighbouring workspace during a workspace switch or a three/four-finger swipe. Upstream: hyprwm/Hyprland#15725 (closed, not planned), PR #14054 (hide off-screen columns, unmerged).

`local-clip-sliding-workspace.patch` (quilt patch, DEP-3 header) fixes it in the renderer:

- `src/render/SlideClip.hpp` (new): `Render::slidingWorkspaceClip()` gives the clip box for a window whose regular workspace is sliding on its own monitor (render offset not zero), and nothing otherwise.
- `src/render/Renderer.cpp`, `IHyprRenderer::renderWindow()`: skips a window entirely outside that box, and clips the surface of the others to it.
- `src/render/gl/GLElementRenderer.cpp`, border draw, and `src/render/decorations/CHyprDropShadowDecoration.cpp`, `render()`: clip the border and the shadow the same way.

At rest (offset zero), on special workspaces and for pinned windows, nothing changes. No header used by plugins changes layout.

## Keyboard back to the window after a panel closes

A shell panel that holds the keyboard (a bar panel, a notification taking keys, an overlay) gives it up by switching its layer surface to keyboard interactivity `none` while it is still mapped for its fade-out. Hyprland 0.55.2 then clears the focused surface and asks to focus the window that had the focus before. That window is still the recorded focus window, so `CFocusState::rawWindowFocus()` takes its "already focused" early return and nobody gets the keyboard: the window keeps its active border but receives no keys. With `input:follow_mouse` 0 or 2 (floating and scrolling workspaces here, and the special workspaces shown over them) a click on that window does not help either, because a click only refocuses when the window under it differs from the focus window; the way out was to focus another window and come back. The same happens when a focus grab (bar popups) ends after its surface is gone.

`local-refocus-window-after-layer.patch` is the one-line source change of upstream commit `271b0d1eb4` ("desktop/focusstate: restore keyboard focus after layer closed", hyprwm/Hyprland#15419): the early return is taken only when a focus surface is recorded. Drop the patch once Debian ships a Hyprland that has that commit.

## Build

```bash
debian/hyprland/build.sh   # no sudo; output in ~/.cache/omarchy-debian/hyprland/
```

It applies every `local-*.patch` here, in name order. `JOBS=4 debian/hyprland/build.sh` runs fewer compilers at once, for a machine in use (each takes about 1G of RAM). The build compiles with `-g1` and makes no `-dbgsym` package, since only the stripped package is kept; the build tree then fits in about 1G of disk. The build dependencies are unpacked into a scratch prefix at the exact versions of the stock build (from its `.buildinfo`); the backports ones come from snapshot.debian.org, checked by SHA-1, because the archive drops them as backports moves on. Nothing is installed system-wide.

## Install

```bash
sudo dpkg -i ~/.cache/omarchy-debian/hyprland/hyprland_0.55.2+ds-1~bpo13+1+local2_arm64.deb
```

Then log out and back in (the running compositor keeps the old binary until then; SDDM's greeter also runs Hyprland).

## Roll back

The stock package is kept in `~/.local/share/omarchy-port/hyprland-rollback/`. From a TTY (Ctrl+Alt+F3) if the session or login screen does not come up:

```bash
sudo dpkg -i ~/.local/share/omarchy-port/hyprland-rollback/hyprland_0.55.2+ds-1~bpo13+1_arm64.deb
sudo systemctl restart sddm
```

## When apt replaces it

The local version sorts above the stock `0.55.2+ds-1~bpo13+1` and below any newer Debian upload, so an official update replaces it cleanly (it is not held). `default/hypr/local-build-check.lua` then shows a notification once per Hyprland version. On a new version, check which of the two fixes it already has (the refocus one is in upstream since `271b0d1eb4`; the slide clipping was not fixed upstream), delete the patches it no longer needs, port the others, update `ver` and the dependency list in `build.sh` (from the new `.buildinfo`), rebuild and reinstall.
