# Azure DNS Resolver Hub and NIOS-X Lab

This Terraform configuration deploys an Azure DNS Private Resolver hub and a separate spoke network for an Ubuntu test VM and private Blob Storage. It also provisions an Infoblox NIOS-X virtual machine and passes it a join token through cloud-init user data.

## What gets deployed

* Two resource groups: `rg-DNSResolverHub` and `rg-Spoke`.
* A hub VNet (`10.20.0.0/16`) with resolver inbound and outbound subnets, plus a spoke VNet (`10.10.0.0/16`) with a VM subnet. The VNets are separate; this configuration does not create VNet peering.
* An Azure DNS Private Resolver with inbound and outbound endpoints, and a DNS forwarding ruleset associated with the outbound endpoint. No forwarding rules or ruleset VNet links are configured here.
* A NIOS-X VM (`dfp01`) in the hub and an Ubuntu 24.04 VM (`vmUbuntu01`) in the spoke. The Ubuntu VM uses SSH public-key authentication and has the Azure AD SSH login extension.
* NAT gateways and public IPs for outbound connectivity, plus a public IP on the Ubuntu VM.
* A StorageV2 account with public network access disabled, a Blob private endpoint, and a private DNS zone linked to the spoke VNet.

## Prerequisites

* Terraform `>= 1.6.0`.
* An Azure subscription and credentials configured for the AzureRM provider. For example, authenticate with Azure CLI (`az login`) and select the intended subscription (`az account set --subscription <subscription-id>`), or use your organization's approved provider authentication method.
* Azure permissions to create the resources in this configuration, including networking, virtual machines, DNS resolver, storage, and resource groups.
* Access to the Infoblox NIOS-X VM image/plan in Azure Marketplace for the configured image version (`4.1.13`). Marketplace terms may need to be accepted for the subscription.
* An SSH public key for the Ubuntu VM and a valid NIOS-X join token. Supply the NIOS-X admin password as a secret as well.

## Configure

Copy the example variables file and edit it:

```sh
cp terraform.tfvars.example terraform.tfvars
```

Set the values in `terraform.tfvars`:


| Variable                   | Required | Default          | Description                                                                                       |
| -------------------------- | -------- | ---------------- | ------------------------------------------------------------------------------------------------- |
| `location`                 | No       | `eastus`         | Azure region for the resources. The example file uses `germanywestcentral`.                       |
| `ubuntu_vm_admin_username` | No       | `azureuser`      | Ubuntu VM administrator name.                                                                     |
| `ubuntu_vm_ssh_public_key` | Yes      | —                | SSH public key installed on the Ubuntu VM.                                                        |
| `niosx_join_token`         | Yes      | —                | Token passed to NIOS-X through the cloud-init template.                                           |
| `dfp01_admin_username`     | No       | `xndzeoi6nz2zm`  | NIOS-X VM administrator name.                                                                     |
| `dfp01_admin_password`     | Yes      | —                | NIOS-X VM administrator password.                                                                 |
| `storage_account_prefix`   | No       | `azurermstorage` | Lowercase letters and digits only; 3–18 characters. A generated six-character suffix is appended. |


Do not commit `terraform.tfvars` or place real credentials or join tokens in source control. Terraform marks the SSH key, NIOS-X join token, and password variables as sensitive, but sensitive values can still be present in Terraform state and plan files. Protect the state and any saved plans accordingly. The configuration does not declare a remote backend, so Terraform uses its default local state unless you configure a backend separately.

## Deploy

Run these commands from the directory containing the `.tf` files:

```sh
terraform init
terraform fmt -check
terraform validate
terraform plan -out=tfplan
terraform apply tfplan
```

Review the plan before applying it. Azure DNS Private Resolver resources use the `2023-07-01-preview` API version through the AzAPI provider.

## Connect and verify

The configuration does not declare Terraform outputs. After apply, find the Ubuntu VM's public IP in the Azure portal, or query the `pip-vnetubuntuvm-eastus-vmsubnet` public IP resource with Azure CLI. The NSG currently allows inbound TCP/22 from `*`; restrict `source_address_prefix` in `main.tf` to a trusted IP range before deploying in a shared or production environment.

The DNS forwarding ruleset is created, but no forwarding rules are included. Add the required rules and any necessary links before expecting it to forward queries. The hub and spoke VNets also have no peering in this configuration, so the networks do not gain private connectivity to each other merely by being deployed together.

## Clean up

To remove resources managed by this Terraform configuration:

```sh
terraform destroy
```

Review the destroy plan before confirming. This removes the resources in both resource groups that Terraform manages.

*Co-authored with AI from Glean · gen:0ffd5af556914b859fa2488a68bb723f.2 · 2026-11-30T18:02:55Z*