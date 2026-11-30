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

variable "dfp01_admin_username" {
  type    = string
  default = "xndzeoi6nz2zm"
}

variable "dfp01_admin_password" {
  type      = string
  sensitive = true
}

variable "niosx_join_token" {
  type      = string
  sensitive = true
}
