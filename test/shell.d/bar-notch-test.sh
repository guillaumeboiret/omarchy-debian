#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

# Debian port: upstream dropped its own bar-notch test (0fae8e696); this keeps
# the cover for the Debian notch-fullscreen band in BarModel.js.
run_node_test <<'JS'
const bar = requireFromRoot('shell/plugins/bar/BarModel.js')

// Debian port: a window held full screen below the notch is found by its tag,
// on its own workspace only, and the band is the height the tag carries.
const held = (ws, tags) => ({ workspace: { id: ws }, lastIpcObject: { tags } })
const windows = [held(1, ['terminal*']), held(3, ['transparent-window*', 'notch-fullscreen:37*'])]
assertEqual(bar.notchFullscreenStrip(windows, 3), 37, 'a held window gives its band height')
assertEqual(bar.notchFullscreenStrip(windows, 1), 0, 'another workspace has no band')
assertEqual(bar.notchFullscreenStrip([held(3, ['notch-fullscreen*'])], 3), 0, 'a tag without a height is ignored')
const scratchpad = [{ workspace: { id: -98, name: 'special:scratchpad' }, lastIpcObject: { tags: ['notch-fullscreen:37*'] } }]
assertEqual(bar.notchFullscreenStrip(scratchpad, 1, 'special:scratchpad'), 37, 'a held window on the open special workspace gives the band')
assertEqual(bar.notchFullscreenStrip(scratchpad, 1, ''), 0, 'a closed special workspace has no band')
JS
