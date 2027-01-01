# The settings pages' drawings of Spotify

Shows the pages of Mod Settings that lead with a drawing of one of Spotify's screens (`Shared/SettingsPreview/PagePreview.h`),
with their real rows, in both looks. Nothing plays and Spotify is not needed; the sample covers come from the network.

    harness/page-preview/build.sh
    xcrun simctl install booted harness/page-preview/build/PagePreviewHarness.app
    xcrun simctl launch booted com.vitrine.pagepreviewharness playlist verify

The first argument names the page: `home`, `library`, `playlist`, `album`, `artist`, `player`, `lyrics`, `bar`, `tabs` and `lock`, and with
an `r` before it the redesign's `rhome`, `rlibrary`, `rplaylist`, `ralbum`, `rartist`, `rsearch` and `rtabs`. The top of `main.m`
lists the rest. `verify` flips every switch and back: the screen has to be drawn again each time, and every row needs a part
in it or a line in `notDrawn`. It writes `tmp/verification.txt` in the app's data container. `tall` writes the whole drawing
to `tmp/tall.png`, which comes out empty past about 2700 pt (the native Artist page).

Spotify's own glyphs are not here, so the native tab bar shows stars. The redesign's Player page is in `harness/player`
(`settings`, `preview`), and Appearance in `harness/appearance-page`.
