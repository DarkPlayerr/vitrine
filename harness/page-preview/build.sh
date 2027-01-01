#!/bin/sh
# The settings pages that lead with a drawing of Spotify (Shared/SettingsPreview), in both looks.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
SRC=$(cd "$HERE/../../tweak/Sources" && pwd)
SDK=$(xcrun --sdk iphonesimulator --show-sdk-path)
OUT="$HERE/build/PagePreviewHarness.app"
rm -rf "$HERE/build"; mkdir -p "$OUT" "$HERE/build/gen"
cd "$SRC"
xcrun -sdk iphonesimulator clang -target arm64-apple-ios17.0-simulator -isysroot "$SDK" \
    -fobjc-arc -g -O0 -Wall -Werror -Wno-deprecated-declarations -I"$SRC" \
    "$HERE/main.m" "$HERE/stubs.m" "$HERE/../app-stubs.m" "$HERE/../scene.m" \
    Shared/SettingsPreview/PagePreview.m Native/SettingsPreview/SpotifyPages.m Redesigned/SettingsPreview/RedesignedPages.m App/SGAppearancePreview.m \
    Native/Home/HomeSettings.m Native/Home/HomeGradientChoices.m Native/Playlist/PlaylistSettings.m Native/Album/AlbumSettings.m Native/Artist/ArtistSettings.m \
    Native/NowPlayingBar/NowPlayingBarSettings.m Native/Navbar/NavbarSettings.m Native/Navbar/NavbarLayout.m Native/Home/HomeGradientSwatches.m Native/Appearance/SGAccentSwatches.m Native/Appearance/SGSwatchCell.m Native/Player/PlayerSettings.m \
    Redesigned/Home/HomeSettings.m Redesigned/Library/LibrarySettings.m Redesigned/Playlist/PlaylistSettings.m Redesigned/Album/AlbumSettings.m \
    Redesigned/Artist/ArtistSettings.m Redesigned/Navbar/NavbarSettings.m Redesigned/NowPlayingBar/NowPlayingBarSettings.m \
    Shared/Player/LockScreenWidgetSettings.m Shared/LockScreenLyrics/LockScreenLyricsSettings.m Shared/AnimatedArtwork/AnimatedArtworkSettings.m \
    Shared/AnimatedArtwork/SGLyricsClipPicture.m Shared/LockScreenLyrics/SGLyricsClip.m Shared/Navigation/TabIcons.m \
    Redesigned/Kit/SGRDiscView.m Redesigned/Kit/SGRMiniatures.m Redesigned/Kit/SGRTokens.m Redesigned/Kit/SGRGlass.m \
    Shared/Navigation/AddTabSheet.m Shared/Navigation/StockTabs.m Shared/Navigation/BarTabs.m Shared/Navigation/StartPageSettings.m \
    Shared/Gestures/TapActionStore.m Shared/Gestures/TapActionsSettings.m Shared/Gestures/GestureZones.m \
    Redesigned/Navbar/NavbarLayout.m Redesigned/Navbar/TabBarColor.m Redesigned/Kit/SGRAccentSwatches.m Core/SGBackdrop.m \
    Settings/SGPage.m Settings/SGPageStyle.m Settings/SGRestartBar.m Settings/SGModPage.m Settings/SGPictureCell.m Settings/SGGlowSwitch.m \
    Core/SGLog.m Core/SGPrefs.m Core/SGViewTree.m Core/SGGlass.m Core/SGBackdropLuma.m Core/SGLegacyGlass.m Core/SGGlassTouch.m Core/SGFlagForce.m Core/SGUIMode.m \
    -framework UIKit -framework QuartzCore -framework CoreGraphics -framework CoreImage -framework CoreText -framework CoreMedia -framework CoreVideo \
    -framework AVFoundation -framework Foundation -framework Accelerate \
    -o "$OUT/PagePreviewHarness"
cat > "$OUT/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>PagePreviewHarness</string>
<key>CFBundleIdentifier</key><string>com.vitrine.pagepreviewharness</string>
<key>CFBundleName</key><string>PagePreviewHarness</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>UIUserInterfaceStyle</key><string>Dark</string>
<key>UILaunchScreen</key><dict/>
<key>UIApplicationSceneManifest</key><dict>
  <key>UIApplicationSupportsMultipleScenes</key><false/>
  <key>UISceneConfigurations</key><dict>
    <key>UIWindowSceneSessionRoleApplication</key><array><dict>
      <key>UISceneConfigurationName</key><string>Default</string>
      <key>UISceneDelegateClassName</key><string>SGRHarnessScene</string>
    </dict></array>
  </dict>
</dict>
</dict></plist>
PLIST
codesign --force --sign - "$OUT"
echo "built $OUT"
