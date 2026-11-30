variable "location" {
  type    = string
  default = "eastus"
}

variable "ubuntu_vm_admin_username" {
  type    = string
  default = "azureuser"
}

variable "ubuntu_vm_ssh_public_key" {
  type      = string
  sensitive = true
}

variable "niosx_join_token" {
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

variable "storage_account_prefix" {
  type    = string
  default = "azurermstorage"

  validation {
    condition     = can(regex("^[a-z0-9]{3,18}$", var.storage_account_prefix))
    error_message = "Use 3–18 lowercase letters or numbers for the prefix."
  }
}
