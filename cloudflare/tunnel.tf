locals {
  team_domain          = "${var.team_name}.cloudflareaccess.com"
  mission_system_route = "${var.mission_system_address}/32"
}

resource "cloudflare_zero_trust_tunnel_cloudflared" "clover" {
  account_id = var.cloudflare_account_id
  name       = "clover"
  config_src = "cloudflare" # if left out, the provider plans "local"

  # Replacing the tunnel invalidates the token stored in 1Password.
  lifecycle {
    prevent_destroy = true
  }
}

# Renames the route in the state. Delete after the next apply.
moved {
  from = cloudflare_zero_trust_tunnel_cloudflared_route.watchdog
  to   = cloudflare_zero_trust_tunnel_cloudflared_route.mission_system
}

# No virtual_network_id: the route is in the built-in default network.
resource "cloudflare_zero_trust_tunnel_cloudflared_route" "mission_system" {
  account_id = var.cloudflare_account_id
  tunnel_id  = cloudflare_zero_trust_tunnel_cloudflared.clover.id
  network    = local.mission_system_route

  # Without this route, there is no remote access.
  lifecycle {
    prevent_destroy = true
  }
}
