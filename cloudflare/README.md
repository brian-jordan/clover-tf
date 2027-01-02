# cloudflare

The Cloudflare Zero Trust setup behind
[clover-nixpkgs](https://github.com/brian-jordan/clover-nixpkgs)' remote access and the mission
systems' WARP client. Run all commands from this directory.

## Layout

| Path | Contents |
| --- | --- |
| `devices.tf` | Device settings, Mesh (device-to-device), device profiles and IPs. Everything but local networks goes through WARP: optional on your devices, locked on mission systems |
| `access.tf` | Who may enroll a device (you, and mission systems by service token), and MFA |
| `gateway.tf` | Network firewall: you reach the mission systems; nothing reaches your devices; mission systems reach only time sync. DNS names `<name>.private` for the mission systems' Mesh IPs |
| `versions.tf` | Provider version, state and plan encryption |
| `variables.tf` | Inputs. Default for the team name |
| `terraform.tfvars` | Private values and IDs, and any overrides (gitignored; see `terraform.tfvars.example`) |
| `op.env` | 1Password references for the secrets |
| `deploy.sh` | Plan, confirm, apply, then a [backup](#state) to 1Password |

Still manual: the 1Password items, the API token, enrolling your own devices, and any Cloudflare
setting not in these files. Your devices get their Mesh IPs (`personal_ips` in `devices.tf`) when they
enroll: after the IP profile is first applied, delete their registrations in the dashboard and enroll them again.

Don't post plan output: it shows the account ID and email.

## Before you change anything

- **Removing a resource block deletes the real thing in Cloudflare.** `prevent_destroy` doesn't help:
  it goes away with the block. To stop managing something but keep it, run
  `op run --env-file=op.env -- tofu state rm <address>` first, then remove its resource block.
- **The service token must never be replaced.** Never apply a plan that destroys or replaces
  `cloudflare_zero_trust_access_service_token.mission_systems`: enrolled boards would lose their
  device profile and, with it, internet and remote access.

## Setup, once

1. Create the API token: Cloudflare dashboard > My Profile > API Tokens > Create Token > Create
   Custom Token. Limit Account Resources to this account and add these Account permissions:

   | Permission | For |
   | --- | --- |
   | Access: Apps and Policies: Edit | Enrollment application and policies |
   | Access: Service Tokens: Edit | Mission systems' enrollment token |
   | Cloudflare One Networks: Edit | Your devices' Mesh IP subnet |
   | Zero Trust: Edit | Organization and MFA, device and Mesh settings, device profiles, Gateway rules |

   Cloudflare's API docs call `Edit` `Write`. For these settings the token is as powerful as the
   dashboard: whoever has it can let themselves in. Keep it only in 1Password.

2. Add these fields to the 1Password item `cloudflare` in the vault `clover`:

   | Field | Value |
   | --- | --- |
   | `api-token` | The token from step 1 |
   | `state-passphrase` | Generated password, 32 characters or more (OpenTofu refuses under 16) |

3. Copy `terraform.tfvars.example` to `terraform.tfvars` and fill it in. On a new machine,
   [restore it and the state](#state) instead.
   For `login_method_id`, run `cf zero-trust identity-providers list` and use the `cloudflare` one.

4. In `nix develop`, run `op run --env-file=op.env -- tofu init`.

5. Only if none of this exists in Cloudflare yet: `touch terraform.tfstate`. `deploy.sh` stops
   without that file.

## Day to day

Edit, then in `nix develop`:

```shell
tofu fmt
./deploy.sh   # shows the plan and asks before applying it
```

After the service token is created or its secret rotated, copy it to 1Password for clover-nixpkgs' `secrets.sh`:

```shell
out() { op run --env-file=op.env -- tofu output -raw "mission_systems_client_$1"; }
op item edit cloudflare --vault clover "warp-client-id[text]=$(out id)" "warp-client-secret[password]=$(out secret)"
```

Changes made in the dashboard to managed settings appear in the next plan, and applying reverts
them. To keep one, copy it into the `.tf` file until the plan is empty. Settings listed under
`ignore_changes` or not set in these files don't appear, and neither do new firewall rules added in
the dashboard.

New provider version: change it in `versions.tf`, then:

```shell
op run --env-file=op.env -- tofu init -upgrade
op run --env-file=op.env -- tofu providers lock -platform=darwin_arm64 -platform=linux_amd64
```

## State

`terraform.tfstate` and saved plans are encrypted with `state-passphrase` and ignored by git.
`deploy.sh` backs up the state and `terraform.tfvars` to the 1Password item `cloudflare`, as the files
`tfstate` and `tfvars`. To restore them:

```shell
op read op://clover/cloudflare/tfstate --out-file terraform.tfstate
op read op://clover/cloudflare/tfvars --out-file terraform.tfvars
```

Losing the state changes nothing in Cloudflare, but `deploy.sh` would then try to create everything
again. Restore the backup first. Without one, [import](https://opentofu.org/docs/language/import/)
each resource.
