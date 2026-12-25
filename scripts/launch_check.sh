#!/bin/zsh
# Opens a built Portora.app with scratch data and a clipboard of its own, and checks that one window appears.
#   scripts/launch_check.sh path/to/Portora.app
# With PORTORA_MODEL set to a local MLX model folder, the app must also summarize its made-up log.
# Only the Portora process this script starts is quit.
set -uo pipefail
app="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
work="$(mktemp -d "/tmp/portora-launch.XXXXXX")"
trap 'rm -rf "$work"' EXIT
cat > "$work/list.swift" <<'EOF'
import CoreGraphics
let pid = Int(CommandLine.arguments[1])!
for w in CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as? [[String: Any]] ?? [] where (w[kCGWindowOwnerPID as String] as? Int) == pid && (w[kCGWindowLayer as String] as? Int) == 0 {
    let b = w[kCGWindowBounds as String] as? [String: Any] ?? [:]
    print((w[kCGWindowIsOnscreen as String] as? Bool) ?? false ? "onscreen" : "hidden", Int(b["Width"] as? Double ?? 0), Int(b["Height"] as? Double ?? 0))
}
EOF
swiftc -O "$work/list.swift" -o "$work/list" || exit 2
mkdir -p "$work/store"; extra=(); [[ -n "${PORTORA_MODEL:-}" ]] && extra=(--env "PORTORA_CHECK_MODEL=$PORTORA_MODEL")
before="$(pgrep -x Portora | sort)"
open -n --env "PORTORA_STORE=$work/store" --env "PORTORA_PASTEBOARD=portora-launch-check" $extra "$app" || exit 1
sleep 6
pid="$(comm -13 <(print -r -- "$before") <(pgrep -x Portora | sort) | grep . | head -1)"
[[ -n "$pid" ]] || { echo "FAIL  the app is not running"; exit 1; }
seen="$("$work/list" "$pid" | awk '$1 == "onscreen" && $2 >= 1200 && $3 >= 700')"
net="$(lsof -a -nP -i -p "$pid" 2>/dev/null | tail -n +2 | wc -l | tr -d ' ')"
kids="$(pgrep -P "$pid" | wc -l | tr -d ' ')"
echo "window: ${seen:-none} · network connections: $net · other programs started: $kids · memory: $(ps -o rss= -p "$pid" | awk '{printf "%.0f MB", $1/1024}')"
sum=skipped
if (( $#extra )); then for i in {1..60}; do [[ -s "$work/store/summary-check.txt" ]] && break; sleep 1; done; sum="$(cat "$work/store/summary-check.txt" 2>/dev/null || echo 'FAILED no answer')"; fi
echo "model summary in the packaged app: $sum"
osascript -e 'quit app id "app.portora.Portora"' 2>/dev/null; sleep 2
kill -0 "$pid" 2>/dev/null && { kill "$pid"; echo "closed with kill"; }
[[ "$(echo "$seen" | grep -c onscreen)" == 1 && "$net" == 0 && "$kids" == 0 && "$sum" != FAILED* ]] && echo "PASS  launch check" || { echo "FAIL  launch check"; exit 1; }
