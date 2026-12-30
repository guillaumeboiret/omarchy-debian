#!/bin/bash
# Debian port of Omarchy — the root-owned copies of Omarchy helpers (run with sudo). Idempotent.
# system-setup.sh runs it (its steps 10 and 29), and `omarchy-debian update` runs it whenever an
# update changed one of these helpers and sudo is already unlocked (the Update button asks for the
# password up front), so a changed helper no longer stops the update with a warning.
set -euo pipefail
OM=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)
(( EUID == 0 )) || { echo "run with sudo"; exit 1; }

# system-setup step 10. Browser theme colour (Omarchy's narrow passwordless rule). A root-owned COPY, never a link
#     into the user-writable tree; the script pins PATH and accepts only a 6-hex-digit colour.
install -o root -g root -m 755 "$OM/bin/omarchy-theme-set-browser-policy" /usr/bin/omarchy-theme-set-browser-policy
#     Same for the Claude extension installer, which elevates only its packaged /usr/bin copy.
install -o root -g root -m 755 "$OM/bin/omarchy-install-chromium-claude" /usr/bin/omarchy-install-chromium-claude
#     Both narrow passwordless rules; the Claude one lets the agents panel (no terminal) seed it.
for rule in omarchy-theme-browser omarchy-chromium-claude; do
  sed 's/^%wheel /%sudo /' "$OM/etc/sudoers.d/$rule" > "/tmp/$rule.sudoers"
  if visudo -cf "/tmp/$rule.sudoers" >/dev/null; then
    install -o root -g root -m 440 "/tmp/$rule.sudoers" "/etc/sudoers.d/$rule"
  fi
  rm -f "/tmp/$rule.sudoers"
done

# system-setup step 29. Passwordless sudo (Omarchy menu > Setup > Security > Passwordless Sudo, and the bar's red lock).
#     omarchy-sudo-passwordless runs its root side via sudo from /usr/bin, as Omarchy's package puts it
#     on Arch. Those are root-owned copies, never symlinks into the checkout: the checkout is
#     user-writable, so a link would hand root to anything running as the user. Arch's ALPM hook
#     revokes every grant before the package replaces the helper; on Debian this step does that before
#     it replaces a changed copy (and stops if revoking fails). The tmpfiles rule clears grants at boot.
if ! cmp -s "$OM/bin/omarchy-sudo-passwordless" /usr/bin/omarchy-sudo-passwordless ||
  ! cmp -s "$OM/bin/omarchy-security-functions" /usr/bin/omarchy-security-functions; then
  if [[ -x /usr/bin/omarchy-sudo-passwordless ]]; then
    /usr/bin/omarchy-sudo-passwordless __package-removing
  fi
  install -o root -g root -m 0755 "$OM/bin/omarchy-security-functions" "$OM/bin/omarchy-sudo-passwordless" /usr/bin/
fi
install -o root -g root -m 0644 "$OM/etc/tmpfiles.d/omarchy-nopasswd-sudo.conf" /etc/tmpfiles.d/
