#
# Resource groups
#
resource "azurerm_resource_group" "rg_dnsresolverhub" {
  name     = "rg-DNSResolverHub"
  location = var.location
}

resource "azurerm_resource_group" "rg_ubuntu" {
  name     = "rgUbuntuVmEastUs"
  location = var.location
}

resource "azurerm_resource_group" "rg_networkwatcher" {
  name     = "NetworkWatcherRG"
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
  resource_group_name = azurerm_resource_group.rg_ubuntu.name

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
  resource_group_name = azurerm_resource_group.rg_ubuntu.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

resource "azurerm_public_ip" "ubuntu_nat_pip" {
  name                = "pipNatUbuntuVm"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg_ubuntu.name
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

resource "azurerm_nat_gateway" "nat_ubuntu" {
  name                    = "natUbuntuVm"
  location                = var.location
  resource_group_name     = azurerm_resource_group.rg_ubuntu.name
  sku_name                = "Standard"
  idle_timeout_in_minutes = 4
}

resource "azurerm_nat_gateway_public_ip_association" "nat_ubuntu_pip" {
  nat_gateway_id       = azurerm_nat_gateway.nat_ubuntu.id
  public_ip_address_id = azurerm_public_ip.ubuntu_nat_pip.id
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

resource "azurerm_virtual_network" "vnet_ubuntu" {
  name                = "vnetUbuntuVm"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg_ubuntu.name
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
  resource_group_name  = azurerm_resource_group.rg_ubuntu.name
  virtual_network_name = azurerm_virtual_network.vnet_ubuntu.name
  address_prefixes     = ["10.10.1.0/24"]

  private_endpoint_network_policies             = "Disabled"
  private_link_service_network_policies_enabled = true
  default_outbound_access_enabled               = false
}

resource "azurerm_subnet" "ubuntu_dns_in" {
  name                 = "snet-inboundmyDNSInboundEndpoint"
  resource_group_name  = azurerm_resource_group.rg_ubuntu.name
  virtual_network_name = azurerm_virtual_network.vnet_ubuntu.name
  address_prefixes     = ["10.10.0.16/28"]

  private_endpoint_network_policies             = "Disabled"
  private_link_service_network_policies_enabled = true

  delegation {
    name = "Microsoft.Network.dnsResolvers"

    service_delegation {
      name    = "Microsoft.Network/dnsResolvers"
      actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
    }
  }
}

resource "azurerm_subnet" "ubuntu_dns_out" {
  name                 = "snet-outbound"
  resource_group_name  = azurerm_resource_group.rg_ubuntu.name
  virtual_network_name = azurerm_virtual_network.vnet_ubuntu.name
  address_prefixes     = ["10.10.0.0/28"]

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

resource "azurerm_subnet_nat_gateway_association" "dnsresolver_out_nat" {
  subnet_id      = azurerm_subnet.dnsresolver_out.id
  nat_gateway_id = azurerm_nat_gateway.nat_dnsresolverhub.id
}

resource "azurerm_subnet_nat_gateway_association" "ubuntu_vm_nat" {
  subnet_id      = azurerm_subnet.ubuntu_vm.id
  nat_gateway_id = azurerm_nat_gateway.nat_ubuntu.id
}

resource "azurerm_subnet_nat_gateway_association" "ubuntu_dns_out_nat" {
  subnet_id      = azurerm_subnet.ubuntu_dns_out.id
  nat_gateway_id = azurerm_nat_gateway.nat_ubuntu.id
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

resource "azurerm_network_interface" "hub_vm" {
  name                = "hub-vm686"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg_dnsresolverhub.name

  ip_configuration {
    name                          = "ipconfig1"
    subnet_id                     = azurerm_subnet.dns_default.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.hub_vm_ip.id
  }
}

resource "azurerm_network_interface_security_group_association" "hub_vm_nsg" {
  network_interface_id      = azurerm_network_interface.hub_vm.id
  network_security_group_id = azurerm_network_security_group.nsg_hub_vm.id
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
  resource_group_name = azurerm_resource_group.rg_ubuntu.name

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
# Key Vault
#
resource "azurerm_key_vault" "ubuntu" {
  name                          = "kvubuntuvmeastus01"
  location                      = var.location
  resource_group_name           = azurerm_resource_group.rg_ubuntu.name
  tenant_id                     = var.tenant_id
  sku_name                      = "standard"
  soft_delete_retention_days    = 7
  purge_protection_enabled      = false
  public_network_access_enabled = true
  enable_rbac_authorization     = false
}

resource "azurerm_key_vault_access_policy" "ubuntu_existing_policy" {
  key_vault_id = azurerm_key_vault.ubuntu.id
  tenant_id    = var.tenant_id
  object_id    = var.key_vault_access_object_id

  secret_permissions = [
    "Get",
    "Set",
    "List",
    "Delete",
    "Recover",
    "Backup",
    "Restore",
    "Purge",
  ]
}

#
# Virtual machines
#
resource "azurerm_linux_virtual_machine" "hub_vm" {
  name                = "hub-vm"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg_dnsresolverhub.name
  size                = "Standard_D2s_v3"
  admin_username      = var.hub_vm_admin_username
  zone                = "1"

  network_interface_ids = [
    azurerm_network_interface.hub_vm.id
  ]

  disable_password_authentication = true

  admin_ssh_key {
    username   = var.hub_vm_admin_username
    public_key = var.hub_vm_ssh_public_key
  }

  identity {
    type = "SystemAssigned"
  }

  source_image_reference {
    publisher = "canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }

  os_disk {
    name                 = "hub-vm_disk1_b9f7e5aa3e614777ade97c9ed67cdfad"
    caching              = "ReadWrite"
    storage_account_type = "Premium_LRS"
    disk_size_gb         = 30
  }

  secure_boot_enabled = true
  vtpm_enabled        = true
}

resource "azurerm_virtual_machine_extension" "hub_vm_aadssh" {
  name                       = "AADSSHLoginForLinux"
  virtual_machine_id         = azurerm_linux_virtual_machine.hub_vm.id
  publisher                  = "Microsoft.Azure.ActiveDirectory"
  type                       = "AADSSHLoginForLinux"
  type_handler_version       = "1.0"
  auto_upgrade_minor_version = true
}

resource "azurerm_linux_virtual_machine" "ubuntu_vm" {
  name                = "vmUbuntu01"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg_ubuntu.name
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

resource "azapi_resource" "dns_resolver_ubuntu" {
  type      = "Microsoft.Network/dnsResolvers@2023-07-01-preview"
  name      = "myDNSPrivateResolver"
  parent_id = azurerm_resource_group.rg_ubuntu.id
  location  = var.location

  body = {
    properties = {
      virtualNetwork = {
        id = azurerm_virtual_network.vnet_ubuntu.id
      }
    }
  }
}

resource "azapi_resource" "dns_resolver_ubuntu_inbound" {
  type      = "Microsoft.Network/dnsResolvers/inboundEndpoints@2023-07-01-preview"
  name      = "myDNSInboundEndpoint"
  parent_id = azapi_resource.dns_resolver_ubuntu.id
  location  = var.location

  body = {
    properties = {
      ipConfigurations = [
        {
          privateIpAllocationMethod = "Dynamic"
          subnet = {
            id = azurerm_subnet.ubuntu_dns_in.id
          }
        }
      ]
    }
  }
}

resource "azapi_resource" "dns_resolver_ubuntu_outbound" {
  type      = "Microsoft.Network/dnsResolvers/outboundEndpoints@2023-07-01-preview"
  name      = "myDNSOutboundEndpoint"
  parent_id = azapi_resource.dns_resolver_ubuntu.id
  location  = var.location

  body = {
    properties = {
      subnet = {
        id = azurerm_subnet.ubuntu_dns_out.id
      }
    }
  }
}

resource "azapi_resource" "dns_ruleset_ubuntu" {
  type      = "Microsoft.Network/dnsForwardingRulesets@2023-07-01-preview"
  name      = "myDNSruleset"
  parent_id = azurerm_resource_group.rg_ubuntu.id
  location  = var.location

  body = {
    properties = {
      dnsResolverOutboundEndpoints = [
        {
          id = azapi_resource.dns_resolver_ubuntu_outbound.id
        }
      ]
    }
  }
}