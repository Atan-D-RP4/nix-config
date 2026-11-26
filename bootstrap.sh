#!/usr/bin/env bash
# Bootstrap the root-owned /etc/nixos checkout and activate the system.
#
# Usage:
#   sudo /etc/nixos/nix/bootstrap.sh
#   sudo REPO=/etc/nixos HOST=nixos-x550jx /etc/nixos/nix/bootstrap.sh
#
# Assumes either the whole dotfiles repo or a standalone tree is at REPO/nix.
# The flake root is always REPO/nix; HOST must be a configured flake output.
# The previous /etc/nixos, if any, should have been moved to
# /etc/nixos.orig-* first; its hardware-configuration.nix is adopted below.
set -euo pipefail
umask 002

REPO="${REPO:-/etc/nixos}"
HOST="${HOST:-nixos-x550jx}"
ADOPT_HARDWARE="${ADOPT_HARDWARE:-1}"

if [[ ${EUID} -ne 0 ]]; then
  echo "Run as root: sudo $0" >&2
  exit 1
fi

if [[ ! -f "$REPO/nix/flake.nix" ]]; then
  echo "No flake at $REPO/nix/flake.nix." >&2
  echo "Clone the repo or copy its nix/ directory to $REPO/nix first (or set REPO=...)." >&2
  exit 1
fi

HOST_SYSTEM_OVERRIDES="$REPO/nix/overrides/hosts/$HOST/system"
if [[ ! -d "$HOST_SYSTEM_OVERRIDES" ]] || \
   ! find "$HOST_SYSTEM_OVERRIDES" -maxdepth 1 -type f -name '*.nix' -print -quit | grep -q .; then
  echo "No system override modules found in $HOST_SYSTEM_OVERRIDES." >&2
  echo "Configure this host in the flake before bootstrapping." >&2
  exit 1
fi

# 1. Adopt the installer-generated hardware config into hosts/$HOST/.  The
#    repo's copy may reflect a different disk layout; fresh installs regenerate UUIDs
#    and subvolume details, so the generated file is authoritative.
if [[ "$ADOPT_HARDWARE" == "1" ]]; then
  old="$(ls -dt /etc/nixos.orig* 2>/dev/null | head -n1 || true)"
  if [[ -n "$old" && -f "$old/hardware-configuration.nix" ]]; then
    install -m 0644 "$old/hardware-configuration.nix" \
      "$REPO/nix/hosts/$HOST/hardware-configuration.nix"
    echo "Adopted $old/hardware-configuration.nix"
  else
    echo "warning: no /etc/nixos.orig*/hardware-configuration.nix to adopt;" \
         "keeping the repo's copy" >&2
  fi
fi

# 2. Root-owned, wheel-writable. Setgid dirs retain group=wheel for new files.
chown -R root:wheel "$REPO"
chmod -R g+rwX "$REPO"
find "$REPO" -type d -exec chmod g+s {} +

# 3. Let the invoking user run git in the root-owned tree; otherwise git
#    refuses with "dubious ownership".
if [[ -n "${SUDO_USER:-}" && "${SUDO_USER}" != "root" ]]; then
  sudo -u "$SUDO_USER" git config --global --add safe.directory "$REPO"
fi

# 4. Optional dotfiles submodules are unrelated to the flake. For a whole-repo
#    clone, prefer the invoking user's SSH key; a nix-only copy skips this.
if [[ -d "$REPO/.git" ]] && command -v git >/dev/null 2>&1; then
  GIT=(git -C "$REPO")
  if [[ -n "${SUDO_USER:-}" && "${SUDO_USER}" != "root" ]]; then
    GIT=(sudo -u "$SUDO_USER" git -C "$REPO")
  fi
  if ! "${GIT[@]}" submodule update --init --recursive; then
    echo "warning: submodule update failed (SSH key?); Nix can still build" >&2
    echo "         retry later as your user: git -C $REPO submodule update --init --recursive" >&2
  fi
  chown -R root:wheel "$REPO"
  chmod -R g+rwX "$REPO"
  find "$REPO" -type d -exec chmod g+s {} +
fi

# 5. Flakes may not be enabled yet on a pristine install. Enable them for
#    this one command; configuration.nix enables them permanently.
NIX_CONFIG="experimental-features = nix-command flakes" \
  nixos-rebuild switch --flake "$REPO/nix#$HOST"

echo
echo "Done."
echo "  system config: sudo nixos-rebuild switch --flake $REPO/nix#$HOST"
echo "  Home Manager is embedded and activated by the system rebuild."
