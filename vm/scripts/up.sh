#!/bin/sh
# up.sh - Start (or build and start) the ft_ping VM

set -eu

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
VM_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

cd "$VM_DIR"

"$SCRIPT_DIR/cluster-setup.sh"

# Check if the box is registered; if not, build it automatically
if ! vagrant box list 2>/dev/null | grep -q "^ft_ping-debian "; then
    echo "==> Box 'ft_ping-debian' is not yet registered. Running build-box.sh..."
    "$SCRIPT_DIR/build-box.sh"
fi

echo "==> Bringing up the ft_ping VM with Vagrant..."
vagrant up

echo ""
echo "=========================================================="
echo "  ft_ping VM is running!"
echo "=========================================================="
echo "  * Connect via SSH:    make vm-ssh   (or: cd vm && vagrant ssh)"
echo "  * Work as project:    sudo -iu alcacere"
echo "  * Synced folder:      /home/alcacere/ft_ping"
echo "=========================================================="
