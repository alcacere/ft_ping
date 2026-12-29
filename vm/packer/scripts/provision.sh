#!/bin/sh
# provision.sh - Configures Docker, users, networking, and SSH inside the Inception VM
# now it has a new conficuration for firefox to setup the browser, add a desktop shortcut
# and add a policy for local certificates, making self-signed ones valid for the browser

set -eu

# Ensure script is running as root
if [ "$(id -u)" -ne 0 ]; then
    echo "ERROR: this script must run as root." >&2
    exit 1
fi

LOGIN="${LOGIN:-alcacere}"

# Validate the username
case "$LOGIN" in
    ''|[!a-z_]*|*[!a-z0-9_-]*)
        echo "ERROR: Invalid username: $LOGIN" >&2
        exit 1
        ;;
esac

echo "==> Setting up Vagrant insecure SSH key..."
VAGRANT_KEY_URL="https://raw.githubusercontent.com/hashicorp/vagrant/main/keys/vagrant.pub"
TMP_KEY="/tmp/vagrant.pub.$$"

curl -fsSL "$VAGRANT_KEY_URL" -o "$TMP_KEY"
if [ ! -s "$TMP_KEY" ]; then
    echo "ERROR: Could not download Vagrant public key." >&2
    exit 1
fi

install_vagrant_key() {
    TARGET_USER="$1"
    TARGET_HOME=$(getent passwd "$TARGET_USER" | cut -d: -f6)
    SSH_DIR="$TARGET_HOME/.ssh"
    AUTH_KEYS="$SSH_DIR/authorized_keys"

    install -d -m 0700 -o "$TARGET_USER" -g "$TARGET_USER" "$SSH_DIR"
    touch "$AUTH_KEYS"

    while IFS= read -r key; do
        if [ -n "$key" ] && ! grep -qF "$key" "$AUTH_KEYS"; then
            printf '%s\n' "$key" >> "$AUTH_KEYS"
        fi
    done < "$TMP_KEY"

    chown "$TARGET_USER:$TARGET_USER" "$AUTH_KEYS"
    chmod 0600 "$AUTH_KEYS"
}

# install ft_ping toolchain

apt-get update
apt-get install -y --no-install-recommends \
    build-essential gdb valgrind tcpdump inetutils-ping \
    iproute2 libcap2-bin git bash-completion



# Install key for vagrant user
install_vagrant_key vagrant
rm -f "$TMP_KEY"

echo "==> Creating login user ($LOGIN)..."
if ! getent passwd "$LOGIN" >/dev/null 2>&1; then
    useradd --create-home --shell /bin/bash "$LOGIN"
fi

usermod -aG sudo "$LOGIN"

# Configure passwordless sudo for LOGIN user
echo "$LOGIN ALL=(ALL) NOPASSWD:ALL" > "/etc/sudoers.d/$LOGIN"
chmod 0440 "/etc/sudoers.d/$LOGIN"
visudo -cf "/etc/sudoers.d/$LOGIN"

echo "==> Configuring SSH service..."
mkdir -p /etc/ssh/sshd_config.d
cat > /etc/ssh/sshd_config.d/00-ft_ping.conf <<EOF
PermitRootLogin no
PubkeyAuthentication yes
PasswordAuthentication no
KbdInteractiveAuthentication no
EOF

sshd -t
systemctl enable ssh

echo "==> Provisioning completed successfully!"
