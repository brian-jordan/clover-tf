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

  # Must match the text Cloudflare stores. Any Mesh IP: they change on re-enrollment.
  traffic        = "net.dst.ip in {${local.mesh_ips}} and net.dst.port in {22 8889 8189}"
  identity       = "identity.email == \"${var.user_email}\""
  device_posture = ""

  rule_settings = {
    check_session = {
      enforce  = true
      duration = "24h0m0s"
    }
  }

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
  identity       = ""
  device_posture = ""

  # Device IPv6 addresses share one range, so none are reachable over IPv6.
  traffic = "net.dst.ip in {${join(" ", concat(local.private_ranges, [
    local.mesh_ips,
    local.personal_ips,
    "2606:4700:cf1:1000::/64",
  ]))}}"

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

# Mission systems reach nothing through WARP but time sync. Updates come from
# the Mac, DNS goes to Gateway outside these rules, and the LAN bypasses WARP.
# They have no user identity (service token), so "not you" matches them and
# fails closed. Replies to your sessions are judged by your rules.
locals {
  # clover-nixpkgs' networking.timeServers.
  time_servers = ["162.159.200.1", "162.159.200.123"]
}

resource "cloudflare_zero_trust_gateway_policy" "mission_systems_time" {
  account_id     = var.cloudflare_account_id
  name           = "Mission systems: time sync"
  description    = ""
  enabled        = true
  action         = "allow"
  precedence     = 6000
  filters        = ["l4"]
  traffic        = "net.dst.ip in {${join(" ", local.time_servers)}} and net.dst.port == 123"
  identity       = ""
  device_posture = ""
}

resource "cloudflare_zero_trust_gateway_policy" "mission_systems_egress" {
  account_id     = var.cloudflare_account_id
  name           = "Mission systems: block the rest"
  description    = ""
  enabled        = true
  action         = "block"
  precedence     = 6001
  filters        = ["l4"]
  traffic        = "net.dst.ip in {0.0.0.0/0 ::/0}"
  identity       = "not(identity.email == \"${var.user_email}\")"
  device_posture = ""
}

locals {
  # Mesh IPs, for <name>.private. Update one when its mission system enrolls again.
  mission_system_ips = { watchdog = "100.96.0.2" }
}

resource "cloudflare_zero_trust_gateway_policy" "mission_system_names" {
  for_each = local.mission_system_ips

  account_id     = var.cloudflare_account_id
  name           = "${each.key}.private"
  description    = ""
  enabled        = true
  action         = "override"
  precedence     = 1000 + index(keys(local.mission_system_ips), each.key)
  filters        = ["dns"]
  traffic        = "dns.fqdn == \"${each.key}.private\""
  identity       = ""
  device_posture = ""

  rule_settings = { override_ips = [each.value] }
}
