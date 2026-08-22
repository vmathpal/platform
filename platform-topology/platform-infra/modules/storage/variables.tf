variable "resource_group_name"        { type = string }
variable "location"                   { type = string }
variable "environment"                { type = string }
variable "private_endpoint_subnet_id" { type = string }
variable "log_analytics_workspace_id" { type = string }
variable "key_vault_key_id"           { type = string }
variable "tags"                       { type = map(string) }
