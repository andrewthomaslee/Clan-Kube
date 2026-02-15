REMOTE="mng-0-$ENV"

echo "==> Fetching kubeconfig for $ENV . . ."

# Fetch rke2.yaml
rsync -e "ssh -i ~/.ssh/industrial-host" "root@$REMOTE:/etc/rancher/rke2/rke2.yaml" "$KUBECONFIG"

# Rename 'default' to '$ENV' (context, cluster, user)
# This assumes the raw config uses 'default' for all entity names.
sed -i "s/: default/: $ENV/g" "$KUBECONFIG"

# Set the correct server address
kubectl --kubeconfig="$KUBECONFIG" config set-cluster "$ENV" --server="https://kube-api-$ENV:6443"
chmod 600 "$KUBECONFIG"

# send secrets to storagebox
echo "📨 Sending kubeconfig to storagebox . . ."
rsync -av -e "ssh -p $STORAGEBOX_PORT -i $HOME/.ssh/industrial-host" "$KUBECONFIG" "$STORAGEBOX_USER"@"$STORAGEBOX_HOST":/home/industrial-host/secrets/"$ENV"/industrial-host.yaml

echo "✅ Done!"