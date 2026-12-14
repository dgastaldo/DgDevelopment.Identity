variable "subscription_id" {
  type = string
}

variable "location" {
  type    = string
  default = "westeurope"
}

variable "sql_admin_login" {
  type    = string
  default = "identityadmin"
}

variable "sql_admin_password" {
  type      = string
  sensitive = true
}

variable "ghcr_username" {
  type = string
}

variable "ghcr_token" {
  type      = string
  sensitive = true
}

variable "fcm_api_key" {
  type      = string
  default   = null
  sensitive = true
}

// SmtpNotificationService (DgDevelopment.Notifications.Abstractions) - host/port/TLS are Aruba's
// fixed values (STARTTLS, not implicit TLS: .NET's SmtpClient doesn't support port 465). Leaving
// smtp_username/smtp_password unset makes the app log emails instead of sending them, same no-op
// fallback deploy/personal/.env.example documents - safe to deploy before a real mailbox exists.
variable "smtp_host" {
  type    = string
  default = "smtps.aruba.it"
}

variable "smtp_port" {
  type    = number
  default = 587
}

variable "smtp_enable_ssl" {
  type    = bool
  default = true
}

variable "smtp_username" {
  type    = string
  default = null
}

variable "smtp_password" {
  type      = string
  default   = null
  sensitive = true
}

variable "smtp_from" {
  type        = string
  default     = null
  description = "Defaults to smtp_username (the mailbox address) if unset."
}
