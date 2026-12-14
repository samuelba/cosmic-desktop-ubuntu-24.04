#!/usr/bin/env bash
# Ubuntu ships no "Pop" cursor theme, so the session fell back to the white Yaru cursor.
set -euo pipefail

sed -i 's/^cursor-theme = "Pop"$/cursor-theme = "Adwaita"/' debian/cosmic-session.gsettings-override
grep -qx 'cursor-theme = "Adwaita"' debian/cosmic-session.gsettings-override

sed -i '/^export DCONF_PROFILE=/a export XCURSOR_THEME="${XCURSOR_THEME:-Adwaita}"' data/start-cosmic
grep -q '^export XCURSOR_THEME=' data/start-cosmic

sed -i 's/^  xwayland,$/  xwayland,\n  adwaita-icon-theme,/' debian/control
grep -qx '  adwaita-icon-theme,' debian/control

# Ubuntu's gpg-agent-ssh.socket sets SSH_AUTH_SOCK before the session starts, and start-cosmic keeps any agent
# already set, so ssh never used the keyring agent and asked for the key passphrase every time.
for p in "$(dirname "$0")"/cosmic-session/*.patch; do
  git apply "$p"
done
grep -q 'gpgconf --list-dirs agent-ssh-socket' data/start-cosmic
