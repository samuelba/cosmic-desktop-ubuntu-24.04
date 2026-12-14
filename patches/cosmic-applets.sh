#!/usr/bin/env bash
# 0001: the network applet showed a connected Wi-Fi as an active VPN, and hid the Wi-Fi, when a saved VPN had the
# same name as the SSID. It matched the SSID against VPN names; the patch matches the profile UUID instead.
set -euo pipefail

for p in "$(dirname "$0")"/cosmic-applets/*.patch; do
  git apply "$p"
done
grep -q 'known_vpns.contains_key(wifi.uuid.as_str())' cosmic-applet-network/src/app.rs
