#!/bin/zsh
# Builds dist/Portora.dmg and its SHA-256. Needs Xcode's Swift 6.2 or later. No administrator rights are used.
set -euo pipefail
cd "$(dirname "$0")/.."
root="$PWD"
[[ "$(uname -m)" == arm64 ]] || { echo "Build this on an Apple Silicon Mac." >&2; exit 1; }

# Source paths are replaced so nothing about the building Mac ends up in the app. Two jobs keep memory use low.
flags=(-c release --arch arm64 -j 2 -Xswiftc -file-prefix-map -Xswiftc "$root=/portora" -Xcc "-ffile-prefix-map=$root=/portora" -Xswiftc -gnone)
swift build $flags --product Portora
bin="$(swift build $flags --show-bin-path)"

app="dist/Portora.app"
rm -rf dist
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources/Licenses"
cp "$bin/Portora" "$app/Contents/MacOS/Portora"
cp Resources/Info.plist "$app/Contents/Info.plist"
printf 'APPL????' > "$app/Contents/PkgInfo"
cp Resources/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
cp LICENSE NOTICE.md "$app/Contents/Resources/Licenses/"
cp -R LICENSES "$app/Contents/Resources/Licenses/Third-party"
cp README.md "$app/Contents/Resources/README.md"
# MLX looks for its Metal shaders here, and the tokenizer for its defaults.
for b in mlx-swift_Cmlx swift-transformers_Hub swift-crypto_Crypto; do
  [[ -d "$bin/$b.bundle" ]] || { echo "$b.bundle was not built." >&2; exit 1; }
  cp -R "$bin/$b.bundle" "$app/Contents/Resources/"
done
[[ -s "$app/Contents/Resources/mlx-swift_Cmlx.bundle/Contents/Resources/default.metallib" ]] || { echo "The Metal shaders are missing." >&2; exit 1; }
strip -S -x "$app/Contents/MacOS/Portora"
# Part of Swift that macOS 15 does not have, so the app carries Apple's copy.
span="libswiftCompatibilitySpan.dylib"
mkdir -p "$app/Contents/Frameworks"
cp "$(dirname "$(dirname "$(xcrun -f swiftc)")")/lib/swift-6.2/macosx/$span" "$app/Contents/Frameworks/"
exe="$app/Contents/MacOS/Portora"
# Only the system's own library folders are searched at run time.
for p in $(otool -l "$exe" | awk '/LC_RPATH/{f=1} f&&/ path /{print $2; f=0}'); do
  [[ "$p" == /usr/lib/swift ]] || install_name_tool -delete_rpath "$p" "$exe" 2>/dev/null
done
install_name_tool -add_rpath @executable_path/../Frameworks "$exe" 2>/dev/null
if otool -L "$exe" "$app/Contents/Frameworks/$span" | grep -v ':$' | grep -v "@rpath/$span" | tail -n +2 | awk '{print $1}' | grep -vE '^(/usr/lib/|/System/Library/)'; then echo "A library outside macOS is needed." >&2; exit 1; fi
if strings -a "$exe" | grep -F "$HOME"; then echo "The app holds a path from this Mac." >&2; exit 1; fi
xattr -cr "$app"
plutil -lint "$app/Contents/Info.plist"
codesign --force --sign - "$app/Contents/Frameworks/$span"
for b in "$app"/Contents/Resources/*.bundle; do codesign --force --sign - "$b"; done
codesign --force --sign - "$app"
codesign --verify --deep --strict --verbose=2 "$app"

stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
cp -R "$app" "$stage/"
cp README.md LICENSE NOTICE.md "$stage/"
ln -s /Applications "$stage/Applications"
hdiutil create -volname Portora -srcfolder "$stage" -fs HFS+ -format UDZO -ov dist/Portora.dmg
hdiutil verify dist/Portora.dmg
(cd dist && shasum -a 256 Portora.dmg | tee Portora.dmg.sha256)
