# Lower precedence numbers are evaluated first. If "enabled" is left out, the
# provider turns the rule off.

resource "cloudflare_zero_trust_gateway_policy" "clover_access" {
  account_id  = var.cloudflare_account_id
  name        = var.team_name
  description = ""
  enabled     = true
  action      = "allow"
  precedence  = 5000
  filters     = ["l4"]

  # Must match the text Cloudflare stores, character for character.
  traffic = join(" or ", [
    for port in [22, 8889, 8189] :
    "(ip.dst == ${var.mission_system_address} and net.dst.port == ${port})"
  ])
  identity       = "identity.email == \"${var.user_email}\""
  device_posture = ""

  rule_settings = {
    check_session = {
      enforce  = true
      duration = "1h0m0s"
    }
  }

  # Without this rule, the default deny blocks all remote access.
  lifecycle {
    prevent_destroy = true
  }
}

resource "cloudflare_zero_trust_gateway_policy" "default_deny" {
  account_id     = var.cloudflare_account_id
  name           = "Default deny for private traffic"
  description    = "A catch-all policy to block all private traffic destined for the RFC1918 address space. This is meant to be your lowest-precedence network policy, which enables you to build allow policies and Access Applications to grant users access to applications and services on your private network. It also includes the default assignment range for Cloudflare One client devices in the CGNat space."
  enabled        = true
  action         = "block"
  precedence     = 10000
  filters        = ["l4"]
  traffic        = "net.dst.ip in {10.0.0.0/8 172.16.0.0/12 192.168.0.0/16 100.96.0.0/12}"
  identity       = ""
  device_posture = ""

  rule_settings = {
    notification_settings = {
      enabled = true
      msg     = "This connection has been blocked by your account default-deny network policy."
    }
  }

  lifecycle {
    prevent_destroy = true
  }
}
