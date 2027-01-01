#!/bin/bash
# Shows the plan, applies it if you type "yes", then backs up the state and variables to 1Password.
# A failed apply is backed up too, because it can still change the state.
set -uo pipefail
cd "$(dirname "$0")" || exit

op run --env-file=op.env -- tofu apply
status=$?
if op item edit cloudflare --vault clover \
  'tfstate[file]=terraform.tfstate' 'tfvars[file]=terraform.tfvars' >/dev/null; then
  echo "Backed up the state and variables to 1Password."
else
  echo "error: the state and variables were not backed up to 1Password" >&2
  status=1
fi
exit $status
