# Backend config is intentionally left partial (see infra/providers.tf).
# The pipeline supplies the concrete values via:
#   terraform init \
#     -backend-config="resource_group_name=rg-tfstate-prod" \
#     -backend-config="storage_account_name=sttfstateprod" \
#     -backend-config="container_name=tfstate" \
#     -backend-config="key=prod.terraform.tfstate"
