variable "rg_name_lnx2" {
  type = string
}

variable "rg_location_lnx2" {
  type = string
}

variable "nsg_name_lnx2" {
  type = string
}

variable "vnet_name_lnx2" {
  type = string
}

variable "vnet_cidr_lnx2" {
  type = list(string)
}

variable "snet_names_lnx2" {
  type    = list(string)
  default = ["subnet-vm1", "subnet-vm2"]
}

variable "pip_name_lnx2" {
  type = string
}

variable "nic_name_lnx2" {
  type = string
}

variable "vm_name_lnx2" {
  type = string
}

variable "sku_size_lnx2" {
  type = string
}

variable "nsg_rules_lnx2" {
  type = list(object({
    name                       = string
    priority                   = number
    direction                  = string
    access                     = string
    protocol                   = string
    source_port_range          = string
    destination_port_range     = string
    source_address_prefix      = string
    destination_address_prefix = string
  }))
}

variable "tags_lnx2" {
  type = map(any)
}

variable "vm_count_lnx2" {
  type    = number
  default = 2
}