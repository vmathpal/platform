output "key_vault_id" { value = azurerm_key_vault.this.id }
output "vault_uri"    { value = azurerm_key_vault.this.vault_uri }
output "cmk_key_id"   { value = azurerm_key_vault_key.cmk.id }
