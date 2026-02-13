rg_name_lnx2     = "rg-tftec-loop-lnx2"
rg_location_lnx2 = "west us 2"
nsg_name_lnx2    = "nsg-tftec-loop-lnx2"
nsg_rules_lnx2 = [
  {
    name                       = "HTTP"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  },
  {
    name                       = "SSH"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
]
vnet_name_lnx2  = "vnet-tftec-loop-lnx2"
vnet_cidr_lnx2  = ["10.0.0.0/16"]
snet_names_lnx2 = ["snet-01", "snet-02"]
vm_count_lnx2   = 2
pip_name_lnx2   = "pip-tftec-loop-lnx2"
nic_name_lnx2   = "nic-tftec-loop-lnx2"
vm_name_lnx2    = "vm-tftec-loop-lnx2"
sku_size_lnx2   = "Standard_D2s_v3"
tags_lnx2 = {
  ambiente = "hml"
  projeto  = "terraform"
  empresa  = "tftec"
}  