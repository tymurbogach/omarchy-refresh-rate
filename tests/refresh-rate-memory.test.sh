#!/bin/bash

# Runs the tool against stub commands and a temporary state directory.
set -euo pipefail

tool="$(cd "$(dirname "$0")/.." && pwd)/bin/refresh-rate-memory"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export XDG_STATE_HOME="$tmp/state" STUB="$tmp/stub"
mkdir -p "$tmp/bin" "$STUB" "$XDG_STATE_HOME/omarchy/monitors"
settings="$XDG_STATE_HOME/omarchy/monitors/settings"
kept="$XDG_STATE_HOME/omarchy/refresh-rate"

stub() { { echo '#!/bin/bash'; cat; } >"$tmp/bin/$1"; chmod +x "$tmp/bin/$1"; }
stub busctl <<<'cat "$STUB/onbattery"'
stub omarchy-hyprland-monitor-laptop <<<'echo eDP-1'
stub omarchy-hyprland-monitor-identity <<<'echo "Laptop Panel"'
stub hyprctl <<<'cat "$STUB/monitors"'
stub omarchy-hyprland-monitor-resolution <<'S'
echo "$*" >>"$STUB/calls"
[[ ! -e $STUB/fail ]] || exit 1
rate=${3#*@}
printf '3840x2160@240\t\t2\t\tExternal\n3072x1920@%s\t\t2\t\tLaptop Panel\n' "$rate" >"$XDG_STATE_HOME/omarchy/monitors/settings"
printf '[{"name":"DP-1","width":3840,"height":2160,"refreshRate":240,"focused":true},{"name":"eDP-1","width":3072,"height":1920,"refreshRate":%s}]' "$rate" >"$STUB/monitors"
S
export PATH="$tmp/bin:$PATH"

source_is() { [[ $1 == battery ]] && echo "b true" >"$STUB/onbattery" || echo "b false" >"$STUB/onbattery"; }
panel_picks() { omarchy-hyprland-monitor-resolution --monitor eDP-1 "3072x1920@$1"; : >"$STUB/calls"; }
check() { [[ $2 == "$3" ]] && echo "ok   $1" || { echo "FAIL $1: expected '$3', got '$2'"; exit 1; }; }
calls() { cat "$STUB/calls"; }

source_is ac; panel_picks 120; "$tool" remember
check "a choice on AC is kept for AC" "$(cat "$kept/ac")" 120
source_is battery; "$tool" apply
check "a source without a rate changes nothing" "$(calls)" ""
panel_picks 60; "$tool" remember
check "a choice on battery is kept for battery" "$(cat "$kept/battery")" 60
check "it leaves AC alone" "$(cat "$kept/ac")" 120

source_is ac; "$tool" remember
check "an unrelated save after a source change keeps AC" "$(cat "$kept/ac")" 120
"$tool" apply
check "AC restores 120, on the laptop display only" "$(calls)" "--monitor eDP-1 3072x1920@120"
"$tool" remember
check "its own write is not a new choice" "$(cat "$kept/ac") $(cat "$kept/battery")" "120 60"
: >"$STUB/calls"; "$tool" apply
check "a rate already set is not set again" "$(calls)" ""

source_is battery; touch "$STUB/fail"
if "$tool" apply; then echo "FAIL a failed apply reports it"; exit 1; fi
rm "$STUB/fail"; "$tool" remember
check "a failed apply does not corrupt battery" "$(cat "$kept/battery")" 60
: >"$STUB/calls"; echo '[]' >"$STUB/monitors"; "$tool" apply
check "a display that is off is left alone" "$(calls)" ""
echo "3072x1920@60.00100		1.6		Laptop Panel" >"$settings"; echo 60 >"$kept/last"; echo 60 >"$kept/battery"; "$tool" remember
check "60.001 is 60" "$(cat "$kept/battery")" 60
