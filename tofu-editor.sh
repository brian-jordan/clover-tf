#!/bin/bash
# For the VS Code extension, which can't unlock the encrypted state: looks up provider settings in an
# empty workspace, with a dummy passphrase. Every other command runs as usual.
[ "$1" = providers ] && export TF_WORKSPACE=editor TF_VAR_state_passphrase=not-the-real-one
exec tofu "$@"
