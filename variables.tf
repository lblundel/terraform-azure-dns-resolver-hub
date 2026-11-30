    variable "subscription_id" {
  type    = string
  default = "4e50ace9-99b6-4abc-b9ab-15cf71a251fd"
}

variable "tenant_id" {
  type    = string
  default = "7693ec66-b5f5-48c3-9360-ad7a48c83951"
}

variable "location" {
  type    = string
  default = "eastus"
}

variable "hub_vm_admin_username" {
  type    = string
  default = "azureuser"
}

variable "hub_vm_ssh_public_key" {
  type      = string
  sensitive = true
}

variable "ubuntu_vm_admin_username" {
  type    = string
  default = "azureuser"
}

variable "ubuntu_vm_ssh_public_key" {
  type      = string
  sensitive = true
}

variable "dfp01_admin_username" {
  type    = string
  default = "xndzeoi6nz2zm"
}

variable "dfp01_admin_password" {
  type      = string
  sensitive = true
}

variable "key_vault_access_object_id" {
  type    = string
  default = "ee757942-e8b9-4639-aa6e-4e22bbe08feb"
}

variable "niosx_join_token" {
  type      = string
  sensitive = true
}
