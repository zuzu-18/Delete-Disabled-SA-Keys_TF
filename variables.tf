variable "project_id" {
  type        = string
  description = "GCP project ID"
}

variable "enable_deletion" {
  type        = bool
  description = "When true, Terraform runs the local cleanup script. Keep false by default for safety."
  default     = false
}

variable "dry_run" {
  type        = bool
  description = "When true, only logs the keys that would be deleted."
  default     = true
}

variable "include_service_account_regex" {
  type        = string
  description = "Optional regex for service account emails to include."
  default     = ".*"
}

variable "exclude_service_account_regex" {
  type        = string
  description = "Optional regex for service account emails to exclude."
  default     = ""
}

variable "execution_nonce" {
  type        = string
  description = "Change this value whenever you intentionally want Terraform to rerun the cleanup."
  default     = "initial"
}

variable "log_file" {
  type        = string
  description = "Path to the local execution log file."
  default     = "logs/deleted_keys.log"
}
