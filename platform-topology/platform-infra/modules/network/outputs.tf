output "vnet_id"                     { value = azurerm_virtual_network.this.id }
output "aks_subnet_id"               { value = azurerm_subnet.aks.id }
output "appgw_subnet_id"             { value = azurerm_subnet.appgw.id }
output "private_endpoint_subnet_id"  { value = azurerm_subnet.private_endpoints.id }
