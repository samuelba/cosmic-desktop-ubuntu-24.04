#!/usr/bin/env bash
# 0001: the network applet showed a connected Wi-Fi as an active VPN, and hid the Wi-Fi, when a saved VPN had the
#       same name as the SSID. It matched the SSID against VPN names; the patch matches the profile UUID instead.
# 0002: the network applet always prompted for VPN passwords and never read or saved them in the keyring
#       (pop-os/cosmic-settings#2031); it now uses the libsecret schema of nm-applet and gnome-shell.
set -euo pipefail

# noble-patch.sh resets tracked files only; drop files an earlier run added.
git clean -fdq -- cosmic-applet-network/src

for p in "$(dirname "$0")"/cosmic-applets/*.patch; do
  git apply "$p"
done
grep -q 'known_vpns.contains_key(wifi.uuid.as_str())' cosmic-applet-network/src/app.rs
