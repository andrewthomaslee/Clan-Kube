# Setup environment for Industrial Host

REPO_ROOT=$(git rev-parse --show-toplevel)
STORAGEBOX_HOST=$(jq -r '.storage.storagebox.hostname' "$REPO_ROOT"/infra.json)
STORAGEBOX_USER=$(jq -r '.storage.storagebox.user' "$REPO_ROOT"/infra.json)
STORAGEBOX_PORT=$(jq -r '.storage.storagebox.port' "$REPO_ROOT"/infra.json)
ENV=$(jq -r '.env' infra.json)


if [ ! -f "$HOME"/.ssh/industrial-host ]; then
    echo "No SSH key found at $HOME/.ssh/industrial-host. Please place it there."
fi

echo "Setting up environment for Industrial Host"
mkdir -p "$REPO_ROOT"/.secrets

# Fetch secrets from storagebox
echo "Fetching secrets from $STORAGEBOX_USER@$STORAGEBOX_HOST . . ."
rsync --delete -av -e "ssh -p $STORAGEBOX_PORT -i $HOME/.ssh/industrial-host" "$STORAGEBOX_USER"@"$STORAGEBOX_HOST":/home/industrial-host/secrets/ "$REPO_ROOT"/.secrets/


# Tailscale Check
if ! tailscale status --json | jq -r '.Self.Online' | grep -q true; then
    echo "🌐 Tailscale is offline. Starting VPN connection..."
    TS_AUTH_KEY=$(cat "$REPO_ROOT"/.secrets/"$ENV"/auth_key)

    tailscale set --auth-key "${TS_AUTH_KEY}?baseURL=https://controlplane.tailscale.com&ephemeral=true&preauthorized=true" \
        --advertise-tags=tag:netsam --accept-routes --operator="$USER"

    echo "✅ Tailscale VPN connection established"
fi

echo "✅ Environment setup complete. Secrets are available at $REPO_ROOT/.secrets/$ENV"

