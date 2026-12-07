variable "subscription_id" { type = string }
variable "tenant_id" { type = string }
variable "location" { type = string }
variable "resource_group_name" { type = string }
variable "suffix" {
  type = string
  validation {
    condition     = can(regex("^[a-z0-9]{4,10}$", var.suffix))
    error_message = "Use one stable lowercase alphanumeric NONPROD suffix (4-10 characters)."
  }
}
variable "apim_publisher_email" {
  description = "Approved NONPROD APIM publisher contact. Keep set while the stage-4 gateway is managed."
  type        = string
  default     = null

  validation {
    condition     = var.apim_publisher_email == null ? true : can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", var.apim_publisher_email))
    error_message = "Use an approved publisher email address without spaces."
  }
}
variable "apim_pilot_enabled" {
  description = "Retain the original gateway and provision the reviewed NONPROD recovery pilot."
  type        = bool
  default     = false
}
variable "apim_session_reconcile" {
  description = "Explicit signed authorization to complete an interrupted APIM web session configuration."
  type        = bool
  default     = false

  validation {
    condition     = !var.apim_session_reconcile || var.apim_web_session != null
    error_message = "An APIM session reconciliation requires the reviewed session configuration."
  }
}

variable "apim_evidence_storage_enabled" {
  description = "Provision the private evidence sink for the existing NONPROD gateway."
  type        = bool
  default     = false

  validation {
    condition     = !var.apim_evidence_storage_enabled || (var.apim_web_session != null && var.deployment_stage == 4 && !var.apim_pilot_enabled)
    error_message = "APIM evidence storage requires the original stage-four browser gateway."
  }
}
variable "apim_web_session" {
  description = "Reviewed configuration for the existing NONPROD APIM gateway. Supplied only by its configuration release."
  type = object({
    secret_name       = string
    backend_hostname  = string
    browser_origins   = list(string)
    web_policy_xml    = string
    web_policy_sha256 = string
    business_operations = map(object({
      method = string
      path   = string
    }))
  })
  default = null

  validation {
    condition = var.apim_web_session == null || (
      var.deployment_stage == 4 && var.apim_publisher_email != null && !var.apim_pilot_enabled
    )
    error_message = "Web sessions require the original stage-four gateway with the recovery pilot disabled."
  }
}
variable "apim_web_policy_fragments" {
  description = "Reviewed raw XML fragments for the NONPROD browser session policy."
  type = map(object({
    value  = string
    sha256 = string
  }))
  default = {}

  validation {
    condition     = length(var.apim_web_policy_fragments) == 0 || var.apim_web_session != null
    error_message = "APIM browser policy fragments require the reviewed web session configuration."
  }
}
variable "postgres_admin_object_id" { type = string }
variable "postgres_admin_name" { type = string }
variable "postgres_admin_type" {
  type    = string
  default = "Group"
  validation {
    condition     = contains(["Group", "User", "ServicePrincipal"], var.postgres_admin_type)
    error_message = "Specify the Entra administrator principal type."
  }
}
variable "postgres_version" {
  type    = string
  default = "17"
}
variable "postgres_bootstrap_ipv4" {
  description = "Temporary operator/runner IPv4; null removes the bootstrap rule."
  type        = string
  default     = null
}
variable "deployment_stage" {
  description = "Monotonic enablement: 0 foundation, 1 migration, 2 API, 3 workers, 4 schedules."
  type        = number
  default     = 0
  validation {
    condition     = contains([0, 1, 2, 3, 4], var.deployment_stage)
    error_message = "deployment_stage must be 0..4. Never lower it on an established deployment."
  }
}
variable "application_image" {
  description = "Private GHCR application image pinned by digest or full commit SHA tag."
  type        = string
  default     = null
  validation {
    condition     = var.application_image == null ? true : can(regex("^ghcr.io/[a-z0-9_/-]+(:[a-f0-9]{40}|@sha256:[a-f0-9]{64})$", var.application_image))
    error_message = "Use a GHCR image pinned by SHA-256 digest or full lowercase Git SHA tag."
  }
}
variable "migration_image" {
  type    = string
  default = null
  validation {
    condition     = var.migration_image == null ? true : can(regex("^ghcr.io/[a-z0-9_/-]+:[a-f0-9]{40}$", var.migration_image))
    error_message = "Use a GHCR image tagged with a full lowercase Git SHA."
  }
}
variable "migration_operation_key" {
  description = "Release-owned migration identity, verified against the signed operation context."
  type        = string
  default     = null
  validation {
    condition     = var.migration_operation_key == null ? true : can(regex("^[a-f0-9]{64}$", var.migration_operation_key))
    error_message = "Use the release controller's SHA-256 operation key."
  }
}
variable "fluent_bit_image" {
  description = "Repository-built sidecar based on the pinned Fluent Bit base; SHA-tagged."
  type        = string
  default     = null
  validation {
    condition     = var.fluent_bit_image == null ? true : can(regex("^ghcr.io/[a-z0-9_/-]+:[a-f0-9]{40}$", var.fluent_bit_image))
    error_message = "Use a SHA-tagged GHCR sidecar image."
  }
}
variable "ghcr_username" { type = string }
variable "nonprod_web_images" {
  description = "Approved private Customer and Manager web image digests."
  type = object({
    customer = string
    manager  = string
  })
  default = null
  validation {
    condition = var.nonprod_web_images == null ? true : (
      can(regex("^ghcr\\.io/krishnadhoundiyal/tirodhan-customer-web@sha256:[a-f0-9]{64}$", var.nonprod_web_images.customer)) &&
      can(regex("^ghcr\\.io/krishnadhoundiyal/tirodhan-operations-web@sha256:[a-f0-9]{64}$", var.nonprod_web_images.manager))
    )
    error_message = "Use Customer and Operations image digests from the approved private GHCR packages."
  }
}

variable "nonprod_web_custom_domains" {
  type        = bool
  default     = false
  description = "Configure the two NONPROD web hostnames after their public DNS records resolve."
}
variable "runtime_env" {
  description = "Explicit nonsecret TIRODHAN runtime values. Optional until the consuming feature is configured."
  type        = map(string)
  default     = {}
  validation {
    condition = alltrue([
      for key in keys(var.runtime_env) :
      contains(split("\n", replace(trimspace(file("${path.module}/../../../deploy/runtime-env.names")), "\r", "")), key)
    ])
    error_message = "runtime_env accepts only declared nonsecret TIRODHAN settings; secrets use Key Vault references."
  }
}
variable "runtime_secret_names" {
  description = "Environment variable -> Key Vault secret name, never secret values."
  type        = map(string)
  default = {
    TIRODHAN_GOOGLE_MAPS_API_KEY              = "google-maps-api-key"
    TIRODHAN_TWOFACTOR_API_KEY                = "twofactor-api-key"
    TIRODHAN_KALEYRA_API_KEY                  = "kaleyra-api-key"
    TIRODHAN_RAZORPAY_KEY_SECRET              = "razorpay-key-secret"
    TIRODHAN_RAZORPAY_WEBHOOK_SECRET          = "razorpay-webhook-secret"
    TIRODHAN_RAZORPAY_WEBHOOK_PREVIOUS_SECRET = "razorpay-webhook-previous-secret"
    TIRODHAN_FCM_CREDENTIALS_JSON             = "fcm-credentials-json"
    TIRODHAN_AUTH_JWT_PRIVATE_KEY_PEM         = "auth-jwt-private-key-pem"
    TIRODHAN_AUTH_JWT_PUBLIC_KEY_PEM          = "auth-jwt-public-key-pem"
    TIRODHAN_GATEWAY_SECRET                   = "gateway-secret"
    TIRODHAN_PHONE_ENCRYPTION_KEYS            = "phone-encryption-keys"
    TIRODHAN_PHONE_LOOKUP_HMAC_KEY            = "phone-lookup-hmac-key"
    TIRODHAN_ADDRESS_ENCRYPTION_KEYS          = "address-encryption-keys"
    TIRODHAN_CUSTOMER_CURSOR_SIGNING_KEY      = "customer-cursor-signing-key"
    TIRODHAN_CUSTOMER_DATA_ENCRYPTION_KEYS    = "customer-data-encryption-keys"
    TIRODHAN_CUSTOMER_DATA_HMAC_KEY           = "customer-data-hmac-key"
    TIRODHAN_CUSTOMER_VAPID_PRIVATE_KEY_PEM   = "customer-vapid-private-key-pem"
  }
}
variable "enabled_runtime_secret_names" {
  description = "Existing runtime Key Vault secret names to bind; names only, never values."
  type        = set(string)
  default     = []
  validation {
    condition = alltrue([
      for name in var.enabled_runtime_secret_names : contains(values(var.runtime_secret_names), name)
    ])
    error_message = "enabled_runtime_secret_names may contain only declared runtime secret names."
  }
}
variable "blob_soft_delete_days" {
  type = number
  validation {
    condition     = var.blob_soft_delete_days >= 1 && var.blob_soft_delete_days <= 365
    error_message = "Provide an approved soft-delete recovery window (1..365 days)."
  }
}
variable "media_cool_after_days" {
  type = number
  validation {
    condition     = var.media_cool_after_days >= 0
    error_message = "Provide an approved nonnegative media cool-tier threshold."
  }
}
variable "media_delete_after_days" {
  type = number
  validation {
    condition     = var.media_delete_after_days > var.media_cool_after_days
    error_message = "Approved media deletion must follow its cool-tier threshold."
  }
}
variable "logs_delete_after_days" {
  type = number
  validation {
    condition     = var.logs_delete_after_days > 0
    error_message = "Provide an approved positive log-retention window."
  }
}
variable "job_schedules" {
  type = map(string)
  default = {
    outbox                 = "* * * * *"
    planning_scheduler     = "* * * * *"
    fleet_timeout          = "* * * * *"
    pending_payment_expiry = "*/5 * * * *"
  }
  validation {
    condition     = toset(keys(var.job_schedules)) == toset(["outbox", "planning_scheduler", "fleet_timeout", "pending_payment_expiry"])
    error_message = "Configure the four existing finite schedules, evaluated in UTC."
  }
}
variable "financial_inventory_schedule" {
  description = "Optional reviewed UTC cron for bounded read-only account/report reconciliation; null creates no additional schedule."
  type        = string
  default     = null
  validation {
    condition     = var.financial_inventory_schedule == null ? true : length(split(" ", var.financial_inventory_schedule)) == 5
    error_message = "Provide an explicitly reviewed five-field UTC cron or null."
  }
}

# Feature jobs are deliberately absent until an explicitly approved UTC cron is supplied.
variable "customer_notifications_schedule" {
  description = "Optional UTC cron for finite customer history and push delivery. Null deploys no job."
  type        = string
  default     = null
  validation {
    condition     = var.customer_notifications_schedule == null ? true : length(split(" ", var.customer_notifications_schedule)) == 5
    error_message = "Supply an approved five-field UTC cron or null."
  }
}
variable "routing_availability_schedule" {
  description = "Optional UTC cron for projected-slot refresh. Requires active regional orchestration. Null deploys no job."
  type        = string
  default     = null
  validation {
    condition     = var.routing_availability_schedule == null ? true : length(split(" ", var.routing_availability_schedule)) == 5
    error_message = "Supply an approved five-field UTC cron or null."
  }
}
