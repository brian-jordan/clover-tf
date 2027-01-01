# clover-tf

OpenTofu for the clover projects. Each directory is separate, with its own state, variables and
README.

| Path | Contents |
| --- | --- |
| [`cloudflare/`](cloudflare/README.md) | WARP for the mission systems and remote access to them: enrollment, device profiles, firewall |
| `flake.nix` | Dev shell with OpenTofu (`nix develop`, from any directory) |
| `tofu-editor.sh` | Set as `opentofu.languageServer.tofu.path` in VS Code, or its OpenTofu extension shows false errors |

**This repo is public.** In each directory:

- Private values go in `terraform.tfvars` (gitignored), with placeholders in
  `terraform.tfvars.example`.
- Secrets stay in 1Password, referenced from `op.env`.
- State is encrypted and gitignored.
