$ErrorActionPreference = "Stop"
$env:SOPS_AGE_KEY             = (gopass show -o homelab/media-stack/age-key)
$env:TF_VAR_state_passphrase  = (gopass show -o homelab/media-stack/state-passphrase)