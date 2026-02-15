# Initialize variables.
REMOTE="mng-0-$ENV"
TOKEN_PATH="$HOME/.kube/tokens"

echo "==> Fetching rke2 Token from: $REMOTE"

# Create the directory if it doesn't exist
mkdir -p "$TOKEN_PATH"

# Use the REMOTE variable to rsync
rsync root@"$REMOTE":/var/lib/rancher/rke2/server/token "$TOKEN_PATH/industrial-host-$ENV.txt"

echo "==> Token:"
cat "$TOKEN_PATH/industrial-host-$ENV.txt"