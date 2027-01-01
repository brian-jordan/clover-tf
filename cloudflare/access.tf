locals {
  team_domain = "${var.team_name}.cloudflareaccess.com"
}

# Edits send the whole organization minus cache_device_posture and
# has_migrated_private_apps, which this provider doesn't know: check them after.
resource "cloudflare_zero_trust_organization" "this" {
  account_id  = var.cloudflare_account_id
  name        = var.organization_name
  auth_domain = local.team_domain

  # If left out, the provider turns this off.
  mfa_required_for_all_apps = true
  mfa_config = {
    allowed_authenticators = ["biometrics"]
    session_duration       = "24h"
  }

  allow_authenticate_via_warp                 = false
  auto_redirect_to_identity                   = false
  deny_unmatched_requests                     = false
  deny_unmatched_requests_exempted_zone_names = []
  disable_end_user_app_creation               = false
  is_ui_read_only                             = false
  strict_service_token_auth                   = true
  warp_auth_non_browser_401                   = false

  lifecycle {
    prevent_destroy = true

    # Its empty values are rejected in configuration.
    ignore_changes = [service_token_inactivity]
  }
}

resource "cloudflare_zero_trust_access_policy" "me" {
  account_id = var.cloudflare_account_id
  name       = "me"
  decision   = "allow"

  include = [{ email = { email = var.user_email } }]
  require = [{ login_method = { id = var.login_method_id } }]
  exclude = []

  # Returned by the API.
  connection_rules = { rdp = {} }

  lifecycle {
    prevent_destroy = true
  }
}

resource "cloudflare_zero_trust_access_application" "device_enrollment" {
  account_id                = var.cloudflare_account_id
  type                      = "warp"
  name                      = "Warp Login App"
  domain                    = "${local.team_domain}/warp"
  allowed_idps              = [var.login_method_id]
  auto_redirect_to_identity = true
  session_duration          = "24h"

  policies = [
    {
      id         = cloudflare_zero_trust_access_policy.me.id
      precedence = 1
    },
    {
      id         = cloudflare_zero_trust_access_policy.mission_systems.id
      precedence = 2
    },
  ]

  lifecycle {
    prevent_destroy = true
  }
}

resource "cloudflare_zero_trust_access_application" "app_launcher" {
  account_id                   = var.cloudflare_account_id
  type                         = "app_launcher"
  name                         = "App Launcher"
  domain                       = local.team_domain
  allowed_idps                 = [var.login_method_id]
  auto_redirect_to_identity    = true
  session_duration             = "24h"
  skip_app_launcher_login_page = false

  policies = [{
    id         = cloudflare_zero_trust_access_policy.me.id
    precedence = 1
  }]

  # MFA methods are registered here.
  lifecycle {
    prevent_destroy = true
  }
}

# Never replace: the mission-systems profile matches its ID. Rotate the secret
# with client_secret_version.
resource "cloudflare_zero_trust_access_service_token" "mission_systems" {
  account_id = var.cloudflare_account_id
  name       = "mission-systems"
  duration   = "forever"

  lifecycle {
    prevent_destroy = true
  }
}

resource "cloudflare_zero_trust_access_policy" "mission_systems" {
  account_id = var.cloudflare_account_id
  name       = "mission-systems"
  decision   = "non_identity"

  include = [{ service_token = { token_id = cloudflare_zero_trust_access_service_token.mission_systems.id } }]
  require = []
  exclude = []
}

output "mission_systems_client_id" {
  value = cloudflare_zero_trust_access_service_token.mission_systems.client_id
}

output "mission_systems_client_secret" {
  value     = cloudflare_zero_trust_access_service_token.mission_systems.client_secret
  sensitive = true
}
