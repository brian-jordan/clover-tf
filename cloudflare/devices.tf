resource "cloudflare_zero_trust_device_settings" "account" {
  account_id = var.cloudflare_account_id

  # Gateway network policies only see traffic that goes through the proxy.
  gateway_proxy_enabled     = true
  gateway_udp_proxy_enabled = true

  root_certificate_installation_enabled = false
  use_zt_virtual_ip                     = true
  disable_for_time                      = 0

  # Destroying this resource deletes the settings in Cloudflare.
  lifecycle {
    prevent_destroy = true
  }
}

resource "cloudflare_zero_trust_device_default_profile" "default" {
  account_id = var.cloudflare_account_id

  # Only these destinations go through the tunnel. The team domain is needed
  # for Access checks on the device's WARP session.
  include = [
    { address = local.mission_system_route },
    { host = local.team_domain },
  ]

  # Keeps the values Cloudflare returns. A field it leaves out or returns as
  # null still gets the provider's default, so check this resource's plan.
  lifecycle {
    ignore_changes = [
      allow_mode_switch,
      allow_updates,
      allowed_to_leave,
      auto_connect,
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
      switch_locked,
      tunnel_protocol,
      uninstall_protection,
      virtual_networks,
    ]
  }
}
