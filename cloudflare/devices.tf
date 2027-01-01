locals {
  # Mesh IPs: Cloudflare's default for mission systems, a separate range for yours.
  mesh_ips     = "100.96.0.0/12"
  personal_ips = "100.80.0.0/24"

  private_ranges = ["10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16"]

  # Bypass WARP. Must not include the Mesh IPs.
  local_networks = [
    for address in concat(local.private_ranges, [
      "169.254.0.0/16",
      "224.0.0.0/24",
      "255.255.255.255/32",
      "fe80::/10",
      "fd00::/8",
      "ff00::/8",
    ]) : { address = address }
  ]
}

resource "cloudflare_zero_trust_device_settings" "account" {
  account_id = var.cloudflare_account_id

  # Needed for Gateway network policies.
  gateway_proxy_enabled     = true
  gateway_udp_proxy_enabled = true

  root_certificate_installation_enabled = false
  use_zt_virtual_ip                     = true # Mesh IP on the interface
  disable_for_time                      = 0

  lifecycle {
    prevent_destroy = true
  }
}

resource "cloudflare_zero_trust_device_default_profile" "default" {
  account_id = var.cloudflare_account_id

  service_mode_v2 = { mode = "warp" }
  switch_locked   = false
  auto_connect    = 0 # stays off until turned on
  tunnel_protocol = "masque"
  exclude         = local.local_networks

  # Keeps Cloudflare's values, but unset ones get the provider default: check the plan.
  lifecycle {
    ignore_changes = [
      allow_mode_switch,
      allow_updates,
      allowed_to_leave,
      captive_portal,
      description,
      disable_auto_fallback,
      enable_device_credential_authentication,
      enable_netbt,
      exclude_office_ips,
      global_acceleration,
      lan_allow_minutes,
      lan_allow_subnet_size,
      register_interface_ip_with_dns,
      sccm_vpn_boundary_support,
      support_url,
      uninstall_protection,
      virtual_networks,
    ]
  }
}

# Cloudflare's defaults minus "private", which would send <name>.private to the
# local network's DNS instead of Gateway (gateway.tf).
resource "cloudflare_zero_trust_device_default_profile_local_domain_fallback" "default" {
  account_id = var.cloudflare_account_id
  domains = [
    for suffix in [
      "home.arpa", "intranet", "internal", "localdomain", "domain", "lan",
      "home", "host", "corp", "local", "localhost", "invalid", "test",
    ] : { suffix = suffix }
  ]
}

# Mesh: devices reach each other's Mesh IPs.
resource "cloudflare_zero_trust_connectivity_settings" "account" {
  account_id           = var.cloudflare_account_id
  offramp_warp_enabled = true
  icmp_proxy_enabled   = false

  lifecycle {
    prevent_destroy = true
  }
}

resource "cloudflare_zero_trust_device_custom_profile" "mission_systems" {
  account_id = var.cloudflare_account_id
  name       = "mission-systems"
  precedence = 100
  match      = "identity.service_token_uuid == \"${cloudflare_zero_trust_access_service_token.mission_systems.id}\""

  service_mode_v2   = { mode = "warp" }
  switch_locked     = true
  allowed_to_leave  = false
  allow_mode_switch = false
  allow_updates     = false # updates come from clover-nixpkgs
  auto_connect      = 60
  tunnel_protocol   = "masque" # needed for Mesh

  exclude = local.local_networks
}

# Applies when a device registers: re-enroll existing ones.
resource "cloudflare_zero_trust_device_subnet" "personal" {
  account_id = var.cloudflare_account_id
  name       = "personal"
  network    = local.personal_ips
}

resource "cloudflare_zero_trust_device_ip_profile" "personal" {
  account_id = var.cloudflare_account_id
  name       = "personal"
  precedence = 1
  match      = "identity.email == \"${var.user_email}\""
  subnet_id  = cloudflare_zero_trust_device_subnet.personal.id
}
