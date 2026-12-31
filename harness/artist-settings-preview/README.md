Build with `./build.sh`. Install the standalone harness on a simulator, then launch
`com.vitrine.artistsettingspreviewharness verify` for the redesigned page or
`native verify` for the native page. Reports are written to the harness's
`tmp/verification.txt`. The app uses locally rendered poster plates and never
loads real photos, account data or audio; remote service flags are not toggled.

The harness exercises the production Artists settings factories, preference
changes/restoration, the single full-width banner, control placement and pinning
while scrolling. The redesigned page's `demo` argument toggles ordinary local
settings; non-header switches leave the header visible. These checks complement
rather than replace opening Screens → Artists in the full simulator application.
