# VMs Linux no Azure com Terraform (estado remoto + Key Vault)

Provisionamento de VMs Linux no Microsoft Azure usando **Terraform**, com:
- **Estado remoto** no Azure Storage (Blob)
- **Segredos** (senha de admin) consumidos do **Azure Key Vault**
- Execução simples via `terraform init/plan/apply/destroy`
- Estrutura de pastas clara e variáveis por ambiente (`.tfvars`)

> ⚠️ **Segurança**: nenhuma senha é versionada no repositório. A senha é lida do **Azure Key Vault** por `data.azurerm_key_vault_secret`.

---

## 🗂 Estrutura do repositório

```text
.
├─ .terraform/                  # cache do Terraform (não versionar)
├─ vm-linux-02/                 # (opcional) exemplo/variação de módulo/projeto
│  ├─ main.tf
│  ├─ outputs.tf
│  ├─ variables.tf
│  └─ versions.tf
├─ hml.tfvars                   # variáveis do ambiente (ex.: homolog)
├─ main.tf
├─ outputs.tf
├─ provider.tf
├─ variables.tf
└─ versions.tf                  # required_providers e backend "azurerm"
```

> Dica: se você optar por trabalhar dentro de `vm-linux-02`, rode os comandos dentro dessa pasta. Caso contrário, use a raiz do repo.

---

## 🧱 O que este projeto cria

- 1+ **Resource Group(s)**
- **Virtual Network** + **Subnet**
- **Network Security Group** (NSG) e regras básicas
- **Public IP** (opcional), **NIC**
- **VM(s) Linux** (ex.: Ubuntu), com:
  - `admin_username` de variável
  - `admin_password` buscada de **Key Vault**
- **Outputs** úteis (ex.: IP público, FQDN, IDs)

> A imagem exata (Ubuntu 22.04, etc.), tamanhos (ex.: `Standard_B2s`) e nomes são definidos nas variáveis.

---

## 🔐 Autenticação e boas práticas

### 1) Autentique no Azure (CLI)
```bash
az login
az account set --subscription "<SUBSCRIPTION_ID>"
```

### 2) Use Service Principal (recomendado para CI/CD)
Crie uma identidade para o Terraform e dê permissão:
```bash
az ad sp create-for-rbac \
  --name "sp-terraform" \
  --role "Contributor" \
  --scopes /subscriptions/<SUBSCRIPTION_ID>
```
Exporte as variáveis de ambiente (sem gravar no código):
```bash
export ARM_CLIENT_ID="<appId>"
export ARM_CLIENT_SECRET="<password>"
export ARM_TENANT_ID="<tenant>"
export ARM_SUBSCRIPTION_ID="<subscriptionId>"
```

> Se você já tem `provider "azurerm"` com `subscription_id`, `client_id`, `client_secret`, `tenant_id`, **considere migrar** para variáveis de ambiente para não vazar segredos.

---

## ☁️ Estado remoto no Azure Storage (Backend)

No `versions.tf` você referencia o backend:
```hcl
terraform {
  backend "azurerm" {}
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}
```

Crie (uma vez) o RG, Storage e Container (se ainda não existirem):
```bash
RG_STATE="rg-state-kv"
STG_NAME="stateremote"
CONTAINER="terraform"

az group create -n "$RG_STATE" -l "brazilsouth"
az storage account create -n "$STG_NAME" -g "$RG_STATE" -l "brazilsouth" --sku Standard_LRS
az storage container create -n "$CONTAINER" --account-name "$STG_NAME"
```

Ao rodar o `init`, passe as configs do backend **sem commitar o access_key**:
```bash
export ARM_ACCESS_KEY=$(az storage account keys list -g "$RG_STATE" -n "$STG_NAME" --query "[0].value" -o tsv)

terraform init \
  -backend-config="resource_group_name=$RG_STATE" \
  -backend-config="storage_account_name=$STG_NAME" \
  -backend-config="container_name=$CONTAINER" \
  -backend-config="key=terraformdanielr2.tfstate"
```

> Alternativamente, você pode usar um **SAS Token** ao invés de `ARM_ACCESS_KEY`.

---

## 🔑 Segredo no Key Vault (senha do admin da VM)

Crie o Key Vault e o segredo (se necessário):
```bash
KV_RG="rg-state-kv"
KV_NAME="rg-state-kv"   # use o seu nome real de KV
SECRET_NAME="vmAdminPassword"

az keyvault create -g "$KV_RG" -n "$KV_NAME"
az keyvault secret set --vault-name "$KV_NAME" --name "$SECRET_NAME" --value "<SENHA_FORTE>"
```

Exemplo de consumo no Terraform:
```hcl
data "azurerm_key_vault" "kv" {
  name                = var.key_vault_name
  resource_group_name = var.key_vault_rg
}

data "azurerm_key_vault_secret" "vm_pwd" {
  name         = var.vm_password_secret_name
  key_vault_id = data.azurerm_key_vault.kv.id
}
```

Uso na VM:
```hcl
resource "azurerm_linux_virtual_machine" "vm" {
  name                            = var.vm_name
  resource_group_name             = azurerm_resource_group.main.name
  location                        = azurerm_resource_group.main.location
  size                            = var.vm_size
  admin_username                  = var.admin_username
  admin_password                  = data.azurerm_key_vault_secret.vm_pwd.value
  disable_password_authentication = false

  network_interface_ids = [azurerm_network_interface.nic.id]

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts"
    version   = "latest"
  }
}
```

---

## ⚙️ Variáveis (exemplo de `variables.tf`)
```hcl
variable "location"                  { type = string }
variable "resource_group_name"       { type = string }
variable "vnet_name"                 { type = string }
variable "subnet_name"               { type = string }
variable "vm_name"                   { type = string }
variable "vm_size"                   { type = string  default = "Standard_B2s" }
variable "admin_username"            { type = string  default = "azureadmin" }
variable "key_vault_rg"              { type = string }
variable "key_vault_name"            { type = string }
variable "vm_password_secret_name"   { type = string  default = "vmAdminPassword" }
variable "create_public_ip"          { type = bool    default = true }
```

Exemplo de `hml.tfvars`:
```hcl
location                = "brazilsouth"
resource_group_name     = "rg-linux-hml"
vnet_name               = "vnet-linux-hml"
subnet_name             = "snet-linux-hml"
vm_name                 = "vm-linux-02"
vm_size                 = "Standard_B2s"
admin_username          = "azureadmin"
key_vault_rg            = "rg-state-kv"
key_vault_name          = "rg-state-kv"
vm_password_secret_name = "vmAdminPassword"
create_public_ip        = true
```

---

## 🚀 Como executar (passo a passo)

> Execute os comandos **na pasta do projeto** (raiz ou `vm-linux-02`, conforme sua escolha).

### 1) Formatar os arquivos
```bash
terraform fmt
```

### 2) Inicializar o backend e plugins
```bash
terraform init \
  -backend-config="resource_group_name=rg-state-kv" \
  -backend-config="storage_account_name=stateremote" \
  -backend-config="container_name=terraform" \
  -backend-config="key=terraformdanielr2.tfstate"
```

### 3) Validar a configuração
```bash
terraform validate
```

### 4) Planejar a execução
```bash
terraform plan -var-file="hml.tfvars"
```

### 5) Aplicar (criar/alterar recursos)
```bash
terraform apply -var-file="hml.tfvars" -auto-approve
```

### 6) Consultar o estado (o que foi criado)
```bash
terraform state list
```

### 7) Outputs úteis
```bash
terraform output
```

### 8) Destruir (cuidado!)
```bash
terraform destroy -var-file="hml.tfvars" -auto-approve
```

---

## 🧪 Conectando na VM (exemplo)

Se você criou IP público:
```bash
ssh azureadmin@<IP_PUBLICO>
```

Se usou senha do Key Vault, ela foi aplicada automaticamente.  
Recomendo depois ativar **SSH Key** e desabilitar `admin_password`.

---

## 🧰 Troubleshooting

- **`Error acquiring the state lock`**  
  Aguarde alguns segundos; se travar, use `-lock=false` temporariamente (com cuidado).

- **`Insufficient privileges to complete the operation`**  
  Garanta que o service principal tem **Contributor** no escopo da assinatura/RG.

- **`Invalid index` / referências nulas**  
  Confira dependências (ex.: `depends_on`) e se variáveis obrigatórias estão no `.tfvars`.

- **Backend `access_key`**  
  Prefira `ARM_ACCESS_KEY` ou **SAS** ao invés de gravar chave no `versions.tf`.

---

## 📄 Licença

Este projeto é distribuído sob a licença MIT. Ajuste conforme necessário.

---

## 📌 Notas

- Testado com **Terraform ≥ 1.6**, `azurerm ~> 4.x`, `random ~> 3.6`.
- Região padrão: `brazilsouth` (ajustável via variáveis).
- Este repositório **não armazena senhas**; a senha das VMs é consumida do **Key Vault**.
