# Fetch secrets from storagebox
echo "sending secrets to storagebox . . ."
rsync --delete -av -e "ssh -p 23 -i $HOME/.ssh/industrial-host" "$REPO_ROOT"/.secrets/"$ENV"/ "$STORAGEBOX_USER"@"$STORAGEBOX_HOST":/home/industrial-host/secrets/"$ENV"/


