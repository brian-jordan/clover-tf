# Any edit sends the whole organization, without two settings this provider
# version doesn't know: cache_device_posture and has_migrated_private_apps.
# Compare them before and after an edit.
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

    # Disabled, with empty values that the provider doesn't accept in
    # configuration. Leaving it out would plan a change.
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

  # Unused, but the API returns it.
  connection_rules = { rdp = {} }

  lifecycle {
    prevent_destroy = true
  }
}

# Decides who can enroll a device.
resource "cloudflare_zero_trust_access_application" "device_enrollment" {
  account_id                = var.cloudflare_account_id
  type                      = "warp"
  name                      = "Warp Login App"
  domain                    = "${local.team_domain}/warp"
  allowed_idps              = [var.login_method_id]
  auto_redirect_to_identity = true
  session_duration          = "24h"

  policies = [{
    id         = cloudflare_zero_trust_access_policy.me.id
    precedence = 1
  }]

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
