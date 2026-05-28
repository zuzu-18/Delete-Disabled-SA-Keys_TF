# Delete Disabled Service Account Keys

This repository provides a safer Terraform wrapper around a local `gcloud` cleanup script that removes user-managed keys from disabled Google Cloud service accounts.

The original version would rerun on every `terraform apply` and the repo contained local state plus execution logs. This version is safer for Git and safer to operate:

- Terraform does nothing unless you explicitly set `enable_deletion = true`.
- Runs default to `dry_run = true`.
- Re-execution requires changing `execution_nonce`, which avoids accidental repeated deletion on every apply.
- Local artifacts like Terraform state, logs, and plugin caches are ignored.

## Files

- `main.tf`: Terraform entrypoint using `terraform_data` and `local-exec`.
- `variables.tf`: input variables and safety switches.
- `terraform.tfvars.example`: example inputs.
- `scripts/delete_disabled_sa_keys.sh`: cleanup script invoked by Terraform.
- `.gitignore`: excludes state, logs, and local Terraform files.

## What it deletes

The script only targets:

- Disabled service accounts in the specified project.
- User-managed service account keys.

It does not touch:

- Active service accounts.
- Google-managed keys.

## Requirements

- Terraform `>= 1.5.0`
- `gcloud` CLI installed and authenticated
- Access to the target project
- IAM permissions that allow listing service accounts, listing keys, and deleting service account keys

## Usage

1. Copy the example vars file:

```bash
cp terraform.tfvars.example terraform.tfvars
```

2. Edit `terraform.tfvars` and set your project ID.

3. Initialize Terraform:

```bash
terraform init
```

4. Run a preview:

```bash
terraform apply -var='enable_deletion=true' -var='dry_run=true' -var='execution_nonce=preview-1'
```

5. Review the log file:

```bash
cat logs/deleted_keys.log
```

6. Run the actual deletion only after reviewing the preview:

```bash
terraform apply -var='enable_deletion=true' -var='dry_run=false' -var='execution_nonce=delete-1'
```

## Optional filters

You can scope the cleanup to matching service accounts:

```bash
terraform apply \
  -var='enable_deletion=true' \
  -var='dry_run=true' \
  -var='include_service_account_regex=.*@your-project\\.iam\\.gserviceaccount\\.com' \
  -var='exclude_service_account_regex=^critical-sa@' \
  -var='execution_nonce=preview-filtered-1'
```

## Git setup and push

Your home directory is already a Git repo, so this folder should be initialized as its own repo before pushing:

```bash
git init -b main
git add .
git commit -m "Add safer Terraform workflow for deleting disabled service account keys"
git remote add origin <your-repo-url>
git push -u origin main
```

## Safety notes

- Keep `dry_run = true` for the first execution in every project.
- Change `execution_nonce` for each intentional run.
- This repository stores no credentials. It uses the currently active local `gcloud` identity.
- Logs can contain service account emails and deleted key IDs, so they are excluded from Git.
