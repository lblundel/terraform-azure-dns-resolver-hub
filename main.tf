#
# Resource groups
#
resource "azurerm_resource_group" "rg_dnsresolverhub" {
  name     = "rg-DNSResolverHub"
  location = var.location
}

resource "azurerm_resource_group" "rg_spoke" {
  name     = "rgDisconnectedSpoke"
  location = var.location
}

#
# NSGs
#
resource "azurerm_network_security_group" "nsg_dnsresolverhub" {
  name                = "nsgDNSResolverHub"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg_dnsresolverhub.name

  security_rule {
    name                       = "AllowDnsTcpOutBound"
    priority                   = 100
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "53"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "AllowDnsUdpOutBound"
    priority                   = 110
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "Udp"
    source_port_range          = "*"
    destination_port_range     = "53"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

resource "azurerm_network_security_group" "nsg_dfp01" {
  name                = "dfp01-securityGroup"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg_dnsresolverhub.name
}

resource "azurerm_network_security_group" "nsg_hub_vm" {
  name                = "hub-vm-nsg"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg_dnsresolverhub.name
}

resource "azurerm_network_security_group" "nsg_nios_x" {
  name                = "NIOS-X-securityGroup"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg_dnsresolverhub.name
}

resource "azurerm_network_security_group" "nsg_ubuntu" {
  name                = "nsgUbuntuVm"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg_spoke.name

  security_rule {
    name                       = "Allow-SSH-From-Trusted"
    priority                   = 1000
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

#
# Public IPs
#
resource "azurerm_public_ip" "hub_vm_ip" {
  name                = "hub-vm-ip"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg_dnsresolverhub.name
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = ["1"]
}

resource "azurerm_public_ip" "nat_pip" {
  name                = "nat-pip"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg_dnsresolverhub.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

resource "azurerm_public_ip" "ubuntu_vm_pip" {
  name                = "pip-vnetubuntuvm-eastus-vmsubnet"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg_spoke.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

resource "azurerm_public_ip" "spoke_nat_pip" {
  name                = "pipNatSpoke"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg_spoke.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

#
# NAT Gateways
#
resource "azurerm_nat_gateway" "nat_dnsresolverhub" {
  name                    = "nat-DNSResolverHub"
  location                = var.location
  resource_group_name     = azurerm_resource_group.rg_dnsresolverhub.name
  sku_name                = "Standard"
  idle_timeout_in_minutes = 4
}

resource "azurerm_nat_gateway_public_ip_association" "nat_dnsresolverhub_pip" {
  nat_gateway_id       = azurerm_nat_gateway.nat_dnsresolverhub.id
  public_ip_address_id = azurerm_public_ip.nat_pip.id
}

resource "azurerm_nat_gateway" "nat_spoke" {
  name                    = "natSpoke"
  location                = var.location
  resource_group_name     = azurerm_resource_group.rg_spoke.name
  sku_name                = "Standard"
  idle_timeout_in_minutes = 4
}

resource "azurerm_nat_gateway_public_ip_association" "nat_spoke_pip" {
  nat_gateway_id       = azurerm_nat_gateway.nat_spoke.id
  public_ip_address_id = azurerm_public_ip.spoke_nat_pip.id
}

#
# VNets
#
resource "azurerm_virtual_network" "vnet_dnsresolverhub" {
  name                = "vnet-DNSResolverHub"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg_dnsresolverhub.name
  address_space       = ["10.20.0.0/16"]
}

resource "azurerm_virtual_network" "vnet_spoke" {
  name                = "vnetSpoke"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg_spoke.name
  address_space       = ["10.10.0.0/16"]
  dns_servers         = []
}

#
# Subnets
#
resource "azurerm_subnet" "dns_default" {
  name                 = "default"
  resource_group_name  = azurerm_resource_group.rg_dnsresolverhub.name
  virtual_network_name = azurerm_virtual_network.vnet_dnsresolverhub.name
  address_prefixes     = ["10.20.0.0/24"]

  private_endpoint_network_policies             = "Disabled"
  private_link_service_network_policies_enabled = true
  default_outbound_access_enabled               = false
}

resource "azurerm_subnet" "dnsresolver_in" {
  name                 = "DNSresolver-in"
  resource_group_name  = azurerm_resource_group.rg_dnsresolverhub.name
  virtual_network_name = azurerm_virtual_network.vnet_dnsresolverhub.name
  address_prefixes     = ["10.20.1.0/28"]

  private_endpoint_network_policies             = "Disabled"
  private_link_service_network_policies_enabled = true
  default_outbound_access_enabled               = false

  delegation {
    name = "Microsoft.Network.dnsResolvers"

    service_delegation {
      name    = "Microsoft.Network/dnsResolvers"
      actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
    }
  }
}

resource "azurerm_subnet" "dnsresolver_out" {
  name                 = "DNSresolver-out"
  resource_group_name  = azurerm_resource_group.rg_dnsresolverhub.name
  virtual_network_name = azurerm_virtual_network.vnet_dnsresolverhub.name
  address_prefixes     = ["10.20.2.16/28"]

  private_endpoint_network_policies             = "Disabled"
  private_link_service_network_policies_enabled = true
  default_outbound_access_enabled               = false

  delegation {
    name = "Microsoft.Network.dnsResolvers"

    service_delegation {
      name    = "Microsoft.Network/dnsResolvers"
      actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
    }
  }
}

resource "azurerm_subnet" "ubuntu_vm" {
  name                 = "vmSubnet"
  resource_group_name  = azurerm_resource_group.rg_spoke.name
  virtual_network_name = azurerm_virtual_network.vnet_spoke.name
  address_prefixes     = ["10.10.1.0/24"]

  private_endpoint_network_policies             = "Disabled"
  private_link_service_network_policies_enabled = true
  default_outbound_access_enabled               = false
}

#
# Subnet associations
#
resource "azurerm_subnet_network_security_group_association" "dnsresolver_in_nsg" {
  subnet_id                 = azurerm_subnet.dnsresolver_in.id
  network_security_group_id = azurerm_network_security_group.nsg_dnsresolverhub.id
}

resource "azurerm_subnet_network_security_group_association" "dnsresolver_out_nsg" {
  subnet_id                 = azurerm_subnet.dnsresolver_out.id
  network_security_group_id = azurerm_network_security_group.nsg_dnsresolverhub.id
}

resource "azurerm_subnet_network_security_group_association" "ubuntu_vm_nsg" {
  subnet_id                 = azurerm_subnet.ubuntu_vm.id
  network_security_group_id = azurerm_network_security_group.nsg_ubuntu.id
}

resource "azurerm_subnet_nat_gateway_association" "dns_default_nat" {
  subnet_id      = azurerm_subnet.dns_default.id
  nat_gateway_id = azurerm_nat_gateway.nat_dnsresolverhub.id
}

resource "azurerm_subnet_nat_gateway_association" "spoke_vm_nat" {
  subnet_id      = azurerm_subnet.ubuntu_vm.id
  nat_gateway_id = azurerm_nat_gateway.nat_spoke.id
}

#
# NICs
#
resource "azurerm_network_interface" "dfp01" {
  name                = "dfp01-lan1"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg_dnsresolverhub.name

  ip_configuration {
    name                          = "ipconfig1"
    subnet_id                     = azurerm_subnet.dns_default.id
    private_ip_address_allocation = "Dynamic"
  }
}

resource "azurerm_network_interface_security_group_association" "dfp01_nsg" {
  network_interface_id      = azurerm_network_interface.dfp01.id
  network_security_group_id = azurerm_network_security_group.nsg_dfp01.id
}

resource "azurerm_network_interface" "nios_x_lan1" {
  name                = "NIOS-X-lan1"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg_dnsresolverhub.name

  ip_configuration {
    name                          = "ipconfig1"
    subnet_id                     = azurerm_subnet.dns_default.id
    private_ip_address_allocation = "Dynamic"
  }
}

resource "azurerm_network_interface_security_group_association" "nios_x_lan1_nsg" {
  network_interface_id      = azurerm_network_interface.nios_x_lan1.id
  network_security_group_id = azurerm_network_security_group.nsg_nios_x.id
}

resource "azurerm_network_interface" "ubuntu_vm" {
  name                = "nicUbuntuVm"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg_spoke.name

  ip_configuration {
    name                          = "ipconfig1"
    subnet_id                     = azurerm_subnet.ubuntu_vm.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.ubuntu_vm_pip.id
  }
}

resource "azurerm_network_interface_security_group_association" "ubuntu_nic_nsg" {
  network_interface_id      = azurerm_network_interface.ubuntu_vm.id
  network_security_group_id = azurerm_network_security_group.nsg_ubuntu.id
}

#
# Virtual machines
#

resource "azurerm_linux_virtual_machine" "ubuntu_vm" {
  name                = "vmUbuntu01"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg_spoke.name
  size                = "Standard_B2s"
  admin_username      = var.ubuntu_vm_admin_username

  network_interface_ids = [
    azurerm_network_interface.ubuntu_vm.id
  ]

  disable_password_authentication = true

  admin_ssh_key {
    username   = var.ubuntu_vm_admin_username
    public_key = var.ubuntu_vm_ssh_public_key
  }

  identity {
    type = "SystemAssigned"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }

  os_disk {
    name                 = "vmUbuntu01_disk1_b8558140a8b649a5aceeaef1acfc4314"
    caching              = "ReadWrite"
    storage_account_type = "Premium_LRS"
    disk_size_gb         = 30
  }
}

resource "azurerm_virtual_machine_extension" "ubuntu_vm_aadssh" {
  name                       = "AADSSHLoginForLinux"
  virtual_machine_id         = azurerm_linux_virtual_machine.ubuntu_vm.id
  publisher                  = "Microsoft.Azure.ActiveDirectory"
  type                       = "AADSSHLoginForLinux"
  type_handler_version       = "1.0"
  auto_upgrade_minor_version = true
}

resource "azurerm_linux_virtual_machine" "dfp01" {
  name                = "dfp01"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg_dnsresolverhub.name
  size                = "Standard_F4s_v2"
  admin_username      = var.dfp01_admin_username
  admin_password      = var.dfp01_admin_password

  network_interface_ids = [
    azurerm_network_interface.dfp01.id
  ]

  disable_password_authentication = false

  plan {
    publisher = "infoblox"
    product   = "infoblox-nios-x-vm"
    name      = "infoblox-nios-x-vm"
  }

  source_image_reference {
    publisher = "infoblox"
    offer     = "infoblox-nios-x-vm"
    sku       = "infoblox-nios-x-vm"
    version   = "4.1.13"
  }

  os_disk {
    name                 = "dfp01xndzeoi6nz2zm"
    caching              = "ReadOnly"
    storage_account_type = "Premium_LRS"
    disk_size_gb         = 60
  }

  # Azure custom_data is base64-encoded cloud-init user-data.
  custom_data = base64encode(templatefile(
    "${path.module}/niosx-user-data.yaml.tftpl",
    { join_token = var.niosx_join_token }
  ))
}

#
# DNS Private Resolver resources (azapi)
#
resource "azapi_resource" "dns_resolver_hub" {
  type      = "Microsoft.Network/dnsResolvers@2023-07-01-preview"
  name      = "DNSResolverHub"
  parent_id = azurerm_resource_group.rg_dnsresolverhub.id
  location  = var.location

  body = {
    properties = {
      virtualNetwork = {
        id = azurerm_virtual_network.vnet_dnsresolverhub.id
      }
    }
  }
}

resource "azapi_resource" "dns_resolver_hub_inbound" {
  type      = "Microsoft.Network/dnsResolvers/inboundEndpoints@2023-07-01-preview"
  name      = "inEndpoint"
  parent_id = azapi_resource.dns_resolver_hub.id
  location  = var.location

  body = {
    properties = {
      ipConfigurations = [
        {
          privateIpAllocationMethod = "Dynamic"
          subnet = {
            id = azurerm_subnet.dnsresolver_in.id
          }
        }
      ]
    }
  }
}

resource "azapi_resource" "dns_resolver_hub_outbound" {
  type      = "Microsoft.Network/dnsResolvers/outboundEndpoints@2023-07-01-preview"
  name      = "outboundDNSResolverHub"
  parent_id = azapi_resource.dns_resolver_hub.id
  location  = var.location

  body = {
    properties = {
      subnet = {
        id = azurerm_subnet.dnsresolver_out.id
      }
    }
  }
}


resource "azapi_resource" "dns_ruleset_hub" {
  type      = "Microsoft.Network/dnsForwardingRulesets@2023-07-01-preview"
  name      = "rulesetDNSResolverHub"
  parent_id = azurerm_resource_group.rg_dnsresolverhub.id
  location  = var.location

  body = {
    properties = {
      dnsResolverOutboundEndpoints = [
        {
          id = azapi_resource.dns_resolver_hub_outbound.id
        }
      ]
    }
  }
}

# Azure Blob Storage account with Private Endpoint
resource "random_string" "storage_suffix" {
  length  = 6
  lower   = true
  upper   = false
  numeric = true
  special = false
}

resource "azurerm_storage_account" "blob" {
  name                     = "${var.storage_account_prefix}${random_string.storage_suffix.result}"
  resource_group_name      = azurerm_resource_group.rg_spoke.name
  location                 = var.location
  account_kind             = "StorageV2"
  account_tier             = "Standard"
  account_replication_type = "LRS"

  https_traffic_only_enabled      = true
  min_tls_version                 = "TLS1_2"
  public_network_access_enabled   = false
  allow_nested_items_to_be_public = false
}

resource "azurerm_private_endpoint" "blob" {
  name                = "${azurerm_storage_account.blob.name}-blob-pe"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg_spoke.name
  subnet_id           = azurerm_subnet.ubuntu_vm.id

  private_service_connection {
    name                           = "${azurerm_storage_account.blob.name}-blob-connection"
    private_connection_resource_id = azurerm_storage_account.blob.id
    subresource_names              = ["blob"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "blob-dns-zone-group"
    private_dns_zone_ids = [azurerm_private_dns_zone.blob.id]
  }
}

resource "azurerm_private_dns_zone" "blob" {
  name                = "privatelink.blob.core.windows.net"
  resource_group_name = azurerm_resource_group.rg_spoke.name
}

resource "azurerm_private_dns_zone_virtual_network_link" "blob" {
  name                  = "blob-private-dns-link"
  resource_group_name   = azurerm_resource_group.rg_spoke.name
  private_dns_zone_name = azurerm_private_dns_zone.blob.name
  virtual_network_id    = azurerm_virtual_network.vnet_spoke.id
  registration_enabled = false
}
