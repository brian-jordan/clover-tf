# state_passphrase comes from op.env, the rest from terraform.tfvars.
# Defaults can be overridden there.

variable "cloudflare_account_id" {
  type = string
}

variable "user_email" {
  description = "The one person allowed to enroll devices and reach the mission system."
  type        = string
}

variable "team_name" {
  description = "Zero Trust team name, also used for the allow rule."
  type        = string
  default     = "clover-access"
}

variable "organization_name" {
  description = "Name in the Zero Trust organization settings."
  type        = string
}

variable "mission_system_address" {
  description = "cloudflare.tunnelAddress in clover-nixpkgs."
  type        = string
  default     = "10.77.0.1"
}

variable "login_method_id" {
  description = "The built-in Cloudflare login method. Not managed here, as it is the only way to sign in."
  type        = string
}

variable "state_passphrase" {
  type      = string
  sensitive = true
}
