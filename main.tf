terraform {
  required_version = ">= 1.5.0"
}

locals {
  script_path = "${path.module}/scripts/delete_disabled_sa_keys.sh"
}

resource "terraform_data" "delete_disabled_sa_keys" {
  count = var.enable_deletion ? 1 : 0

  triggers_replace = {
    project_id                    = var.project_id
    dry_run                       = tostring(var.dry_run)
    include_service_account_regex = var.include_service_account_regex
    exclude_service_account_regex = var.exclude_service_account_regex
    execution_nonce               = var.execution_nonce
    log_file                      = var.log_file
  }

  provisioner "local-exec" {
    command     = local.script_path
    interpreter = ["/usr/bin/env", "bash"]

    environment = {
      PROJECT_ID                    = var.project_id
      DRY_RUN                       = tostring(var.dry_run)
      INCLUDE_SERVICE_ACCOUNT_REGEX = var.include_service_account_regex
      EXCLUDE_SERVICE_ACCOUNT_REGEX = var.exclude_service_account_regex
      LOG_FILE                      = var.log_file
    }
  }
}
