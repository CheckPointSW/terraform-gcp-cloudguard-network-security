# Check Point CloudGuard Single Gateway and Management

Terraform module which deploys a single gateway and management of Check Point Security Gateways with IPv4 and IPv6 dual-stack support.

These types of Terraform resources are supported:
- [Instance Template](https://www.terraform.io/docs/providers/google/r/compute_instance_template.html)
- [Firewall](https://www.terraform.io/docs/providers/google/r/compute_firewall.html) - conditional creation
- [Instance Group Manager](https://www.terraform.io/docs/providers/google/r/compute_region_instance_group_manager.html)
- [Compute instance](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_instance).

See Check Point's documentation for Single [here](https://supportcenter.checkpoint.com/supportcenter/portal?eventSubmit_doGoviewsolutiondetails=&solutionid=sk114577).

## Usage

### Basic IPv4 Deployment

```hcl
provider "google" {
    credentials = "path/to/service-account-key.json"
    project     = "project-id"
    region      = "region"
}

module "example_module" {
    source  = "CheckPointSW/cloudguard-network-security/gcp//modules/single"
    version = "~> 1.0"

    # --- Project Configuration ---
    project_id                           = "your-gcp-project-id"
    
    prefix                               = "chkp-single-tf-"
    source_image                         = ""
    os_version                           = "R8210"
    license                              = "BYOL"
    installation_type                    = "Gateway only"
    management_interface                 = "Ephemeral Public IP (eth0)"
    admin_shell                          = "/etc/cli.sh"
    public_ssh_key                       = "ssh-rsa xxxxxxxxxxxxxxxxxxxxxxxx imported-openssh-key"
    maintenance_mode_password            = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
    generate_password                    = false
    allow_upload_download                = true
    sic_key                              = "xxxxxxxxx"
    management_gui_client_network        = "0.0.0.0/0"

    # --- Quick connect to Smart-1 Cloud ---
    smart_1_cloud_token                  = "xxxxxxxxxxxxxxxxxxxxxxxx"

    # --- Networking ---
    zone                                 = "us-central1-a"
    network_name                         = ""
    subnetwork_name                      = ""
    network_cidr                         = "10.0.0.0/24"
    network_tcp_source_ranges            = "0.0.0.0/0"
    network_icmp_source_ranges           = ""
    network_udp_source_ranges            = ""
    network_sctp_source_ranges           = ""
    network_esp_source_ranges            = ""
    num_additional_networks              = 1
    external_ip                          = "static"
    internal_network1_name               = ""
    internal_network1_subnetwork_name    = ""
    internal_network1_cidr               = "10.0.1.0/24"

    # --- Instance Configuration ---
    machine_type                         = "n2-standard-4"
    boot_disk_type                       = "SSD Persistent Disk"
    boot_disk_size                       = 200
    enable_monitoring                    = false
}
```

<details>
<summary><b>Click to expand: IPv6 Dual-Stack Deployment Example</b></summary>

```hcl
provider "google" {
    credentials = "path/to/service-account-key.json"
    project     = "project-id"
    region      = "region"
}

module "example_ipv6_module" {
    source  = "CheckPointSW/cloudguard-network-security/gcp//modules/single"
    version = "~> 1.0"

    # --- Project Configuration ---
    project_id                           = "your-gcp-project-id"
    
    prefix                               = "chkp-single-ipv6-"
    source_image                         = ""
    os_version                           = "R8210"
    license                              = "BYOL"
    installation_type                    = "Gateway only"
    management_interface                 = "Ephemeral Public IP (eth0)"
    admin_shell                          = "/etc/cli.sh"
    public_ssh_key                       = "ssh-rsa xxxxxxxxxxxxxxxxxxxxxxxx imported-openssh-key"
    maintenance_mode_password            = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
    generate_password                    = false
    allow_upload_download                = true
    sic_key                              = "xxxxxxxxx"
    management_gui_client_network        = "0.0.0.0/0"

    # --- Quick connect to Smart-1 Cloud ---
    smart_1_cloud_token                  = "xxxxxxxxxxxxxxxxxxxxxxxx"

    # --- IPv6 Dual-Stack Configuration ---
    ip_stack_type                        = "IPV4_IPV6"
    
    # --- Networking ---
    zone                                 = "us-central1-a"
    network_name                         = ""
    subnetwork_name                      = ""
    network_cidr                         = "10.0.0.0/24"
    network_ipv6_ula                     = ""  # Leave empty for auto-generation
    external_ip                          = "static"
    
    # --- IPv4 Firewall Rules ---
    network_tcp_source_ranges            = "0.0.0.0/0"
    network_icmp_source_ranges           = ""
    network_udp_source_ranges            = ""
    network_sctp_source_ranges           = ""
    network_esp_source_ranges            = ""
    
    # --- IPv6 Firewall Rules ---
    network_tcp_ipv6_source_ranges       = "::/0"
    network_icmp_ipv6_source_ranges      = ""
    network_udp_ipv6_source_ranges       = ""
    network_sctp_ipv6_source_ranges      = ""
    network_esp_ipv6_source_ranges       = ""
    
    # --- Additional Networks ---
    num_additional_networks              = 1
    internal_network1_name               = ""
    internal_network1_subnetwork_name    = ""
    internal_network1_cidr               = "10.0.1.0/24"
    internal_network1_ipv6_ula           = ""  # Leave empty for auto-generation

    # --- Instance Configuration ---
    machine_type                         = "n2-standard-4"
    boot_disk_type                       = "SSD Persistent Disk"
    boot_disk_size                       = 200
    enable_monitoring                    = false
}
```

</details>

## VPC
For each network and subnet variable, you can choose whether to create a new network with a new subnet or to use an existing one.
- If you want to create a new network and subnet, please input a subnet CIDR block for the desired new network - In this case, the network name and subnetwork name will not be used:

    ```
    network_cidr = "10.0.1.0/24"
    network_name = ""       # Leave empty when specifying a CIDR
    subnetwork_name = ""    # Leave empty when specifying a CIDR
    ```

- Otherwise, if you want to use existing network and subnet, please leave empty double quotes in the CIDR variable for the desired network:

    ```
    network_cidr = ""
    network_name = "network_name"
    subnetwork_name = "subnetwork_name"
    ```

## Multi-Project (Shared VPC) Support
To attach the management or single gateway to networks that live in a different host project (Shared VPC), set:

```
project_id = "service-project-id"        # provider context
network_project = "host-project-id"      # external network lives here
# For additional internal networks in single gateway deployments: 
internal_network1_project = "host-project-id"  # internal network lives here (when using additional networks)
```

Leave the network project variable(s) empty when network(s) are in the same project.
### Limitation
Shared VPC is not supported across organizations. The host project and service project must be in the same organization.

## IPv6 Dual-Stack Support
This module supports IPv6 dual-stack networking alongside IPv4. Additional required deployment steps are described in [sk184620 - IPv6 support for CloudGuard Network Security in GCP](https://support.checkpoint.com/results/sk/sk184620). To enable IPv6:

1. Set `ip_stack_type = "IPV4_IPV6"` to enable dual-stack support
2. Configure IPv6 ULA ranges for networks:
   ```hcl
   network_ipv6_ula = ""                              # External network IPv6 ULA (leave empty - uses external access type)
   internal_network1_ipv6_ula = ""                    # Internal network IPv6 ULA (leave empty for auto-generation)
   ```
   **Recommendation**: Leave IPv6 ULA ranges empty (`""`) for all networks. External networks use external access type and will not generate ULA ranges (unless external_ip is set to none), while internal networks will have GCP automatically generate valid ULA ranges.

3. Configure IPv6 firewall rules (optional):
   ```hcl
   network_tcp_ipv6_source_ranges = "::/0"           # Allow IPv6 TCP from anywhere
   network_icmp_ipv6_source_ranges = ""              # Disable IPv6 ICMP
   ```

**IPv6 Access Types:**
- **External networks**: Get global IPv6 addresses (not ULA) when `external_ip != "none"`
- **Internal networks**: Use ULA IPv6 addresses for private communication
- **Private IPv6 only**: Set `external_ip = "none"` for internal ULA IPv6 only

**IPv6 ULA Requirements:**
- Must use `fd20::/20` prefix range (fd20:0000:0000::/48 to fd20:0fff:ffff::/48)
- Must be `/48` network size
- Examples: `fd20:0123:4567::/48`, `fd20:0abc:def0::/48`, `fd20:0999:1234::/48`
- **Important**: Once a ULA range has been used, it cannot be reused (even if the network has been deleted)
- **Note**: When deploying a new VPC and specifying a ULA field, the corresponding CIDR field is **mandatory** (e.g., if specifying `network_ipv6_ula`, then `network_cidr` is required; if specifying `internal_network1_ipv6_ula`, then `internal_network1_cidr` is required)
- **Recommendation**: Leave IPv6 ULA ranges empty (`""`). When deploying a new VPC with only the CIDR field specified (and ULA left empty), GCP will automatically generate valid ULA ranges for private networks

## Firewall Rules
To create Firewall and allow traffic for ICMP, TCP, UDP, SCTP or/and ESP - enter list of Source IP ranges.

```
ICMP_traffic = "123.123.0.0/24, 234.234.0.0/24"
TCP_traffic = "0.0.0.0/0"
UDP_traffic = "0.0.0.0/0"
SCTP_traffic = "0.0.0.0/0"
ESP_traffic = "0.0.0.0/0"
```

Please leave empty "" for a protocol if you want to disable traffic for it.

## Images
You can choose to either deploy with the latest image or with a custom image.
- If you want to deploy with the latest image leave the `source_image` empty or with `"latest"` keyword and specify the `os_version`, `license`, and `installation_type`:

  ```
  source_image = ""
  os_version = "R8210"
  license = "BYOL"
  installation_type = "Gateway only"
  ```

- Otherwise specify the `source_image` with the path to the image:

  ```
  source_image = "check-point-r8210-gw-byol-single-467-991002379-v20261217-j54"
  os_version = ""     # Leave empty when specifying an image
  license = ""        # Leave empty when specifying an image
  installation = ""   # Leave empty when specifying an image
  ```

If you want to deploy with a specific image you can checkout this section to get a list of images to deploy with:
1. Download and install [`gcloud cli`](https://cloud.google.com/sdk/docs/install-sdk).
2. Make sure you are logged in using `gcloud auth login`.
3. Run for:<br/>
   - Management only:<br/>
     `gcloud compute images list --project "checkpoint-public" --filter="name~'^check-point-VERSION-LICENSE-[0-9]{3}-[0-9]{3,}-v[0-9]{8,}.*'" --format="table(name, creationTimestamp:sort=2:reverse)"`.<br/>
   - Gateway only:<br/>
     `gcloud compute images list --project "checkpoint-public" --filter="name~'^check-point-VERSION-gw-LICENSE-single-[0-9]{3}-[0-9]{3,}-v[0-9]{8,}.*'" --format="table(name, creationTimestamp:sort=2:reverse)"`.<br/>
   - Gateway and Management (Standalone):<br/>
     `gcloud compute images list --project "checkpoint-public" --filter="name~'^check-point-VERSION-LICENSE-sa-[0-9]{3}-[0-9]{3,}-v[0-9]{8,}.*'" --format="table(name, creationTimestamp:sort=2:reverse)"`.<br/>
   - Manual Configuration:<br/>
     `gcloud compute images list --project "checkpoint-public" --filter="name~'^check-point-VERSION-LICENSE-mc-[0-9]{3}-[0-9]{3,}-v[0-9]{8,}.*'" --format="table(name, creationTimestamp:sort=2:reverse)"`.<br/>

    Replace:
    - `VERSION` with either `r8120`, `r82`, `r8210`, `r8220`.
    - `LICENSE` with either `byol` or `payg`.
4. Choose the image name you want. Note that the newest one are the top of the list.

## NIC Type Configuration
For R82.20 and above, Google Virtual NIC (gVNIC) is the default network interface for improved network performance. For older versions, VirtIO (VIRTIO_NET) is used.

To override the auto-detected NIC type, set the `nic_type` variable:
```hcl
nic_type = "VIRTIO_NET"    # Force VirtIO on R82.20+
```

## Boot disk encryption

Boot disks use Google-managed encryption when `boot_disk_kms_key` is omitted or empty. To use an existing Cloud KMS key, set the optional input:

```hcl
boot_disk_kms_key = "projects/my-project/locations/us-central1/keyRings/firewall/cryptoKeys/boot-disk"
```

Grant the deployment project's Compute Engine service agent `roles/cloudkms.cryptoKeyEncrypterDecrypter` on the key before deployment. The key must use a [supported location](https://cloud.google.com/compute/docs/disks/customer-managed-encryption). Keys in another project are supported when access and organization policies permit them. This module does not create keys or manage key permissions.

Enabling or changing the key requires replacement of existing boot disks. Keep the key available for the lifetime of the disks and any dependent backups.

## Inputs
| Name | Description | Type | Allowed values | Default | Required |
| -----| ----------- | ---- | ---------------| ------- | -------- |
| project_id | Personal project ID. The project indicates the default GCP project all of your resources will be created in. The project ID must be 6-30 characters long, start with a letter, and can only include lowercase letters, numbers, hyphenst and cannot end with a hyphen. | string | N/A | "" | Yes |
| zone | The zone determines what computing resources are available and where your data is stored and used. | string | List of allowed [Regions and Zones](https://cloud.google.com/compute/docs/regions-zones?_ga=2.31926582.-962483654.1585043745) | us-central1-a | Yes |
| source_image | The single gateway or management image name.<br/>Leave empty or set to "latest" in order to deploy with the latest image. | string | "" | N/A | No |
| os_version | GAIA OS Version. Required only if you choose to get the latest image. | string | R8120;<br/> R82;<br/> R8210;<br/> R8220; | "R8210" | No |
| installation_type | Installation type. Required only if you choose to get the latest image. | string | Gateway only;<br/> Management only;<br/> Manual Configuration;<br/>Gateway and Management (Standalone); | Gateway only | No |
| license | Checkpoint license (BYOL or PAYG). Required only if you choose to get the latest image. | string | BYOL;<br/>PAYG; | BYOL | No |
| prefix | The prefix to use for resource naming | string | N/A | chkp-single-tf | No |
| machine_type | Machine types determine the specifications of your machines, such as the amount of memory, virtual cores, and persistent disk limits an instance will have. | string | [Learn more about Machine Types](https://cloud.google.com/compute/docs/machine-types?hl=en_US&_ga=2.267871494.-962483654.1585043745) | n2-standard-4 | No |
| network_name | network ID in the chosen zone. The network determines what network traffic the instance can. | string | N/A | N/A | No |
| subnetwork_name | subNetwork ID in the chosen zone. The subNetwork determines what network traffic the instance can access. | string | N/A| N/A | No |
| network_cidr | The range of internal addresses that are owned by this network, only IPv4 is supported (e.g. "10.0.0.0/8" or "192.168.0.0/16"). | string | N/A | "" | No |
| network_ipv6_ula | The IPv6 ULA range for the external network. Use this field when the network is private (external_ip = "none"). Recommended to keep empty - GCP will auto-generate when ip_stack_type is IPV4_IPV6. If specified, must be a valid /48 ULA range within fd20::/20 (fd20:0000:0000::/48 to fd20:0fff:ffff::/48). | string | fd20:0xxx:xxxx::/48 | "" | No |
| network_project | The project ID where the external network/subnetwork reside (shared VPC host). Empty -> same as provider project. | string | N/A | "" | No |
| ip_stack_type | The IP stack type for network interfaces. Set to IPV4_IPV6 for dual-stack support. | string | IPV4_ONLY;<br/>IPV4_IPV6; | IPV4_ONLY | No |
| TCP_traffic | Allow TCP traffic from the Internet. For multiple ranges split them by a comma e.g. "123.123.0.0/0, 234.234.0.0./0". | string | Traffic is only allowed from sources within these IP address ranges. Use CIDR notation when entering ranges. For gateway all ports are allowed. For management allowed ports are: 257,18191,18210,18264,22,443,18190,19009 [Learn more](https://cloud.google.com/vpc/docs/vpc?_ga=2.36703144.-962483654.1585043745#firewalls)| N/A | No |
| ICMP_traffic | Source IP ranges for ICMP traffic. For multiple ranges split them by a comma e.g. "123.123.0.0/0, 234.234.0.0./0". | string | Traffic is only allowed from sources within these IP address ranges. Use CIDR notation when entering ranges. For gateway only. [Learn more](https://cloud.google.com/vpc/docs/vpc?_ga=2.36703144.-962483654.1585043745#firewalls) | N/A | No |
| UDP_traffic | Source IP ranges for UDP traffic. For multiple ranges split them by a comma e.g. "123.123.0.0/0, 234.234.0.0./0". | string | Traffic is only allowed from sources within these IP address ranges. Use CIDR notation when entering ranges. For gateway only - all ports are allowed. [Learn more](https://cloud.google.com/vpc/docs/vpc?_ga=2.36703144.-962483654.1585043745#firewalls) | N/A | No |
| SCTP_traffic | Source IP ranges for SCTP traffic. For multiple ranges split them by a comma e.g. "123.123.0.0/0, 234.234.0.0./0". | string | Traffic is only allowed from sources within these IP address ranges. Use CIDR notation when entering ranges. For gateway only - all ports are allowed. [Learn more](https://cloud.google.com/vpc/docs/vpc?_ga=2.36703144.-962483654.1585043745#firewalls) | N/A | No |
| ESP_traffic | Source IP ranges for ESP traffic. For multiple ranges split them by a comma e.g. "123.123.0.0/0, 234.234.0.0./0". | string | Traffic is only allowed from sources within these IP address ranges. Use CIDR notation when entering ranges. For gateway only. [Learn more](https://cloud.google.com/vpc/docs/vpc?_ga=2.36703144.-962483654.1585043745#firewalls) | N/A | No |
| network_tcp_ipv6_source_ranges | Source IPv6 ranges for TCP traffic. For multiple ranges split them by a comma e.g. "2001:db8::/32, ::/0". | string | IPv6 traffic is only allowed from sources within these IP address ranges. Use IPv6 CIDR notation. For gateway all ports are allowed. | "" | No |
| network_icmp_ipv6_source_ranges | Source IPv6 ranges for ICMP traffic. For multiple ranges split them by a comma e.g. "2001:db8::/32, ::/0". | string | IPv6 traffic is only allowed from sources within these IP address ranges. Use IPv6 CIDR notation. For gateway only. | "" | No |
| network_udp_ipv6_source_ranges | Source IPv6 ranges for UDP traffic. For multiple ranges split them by a comma e.g. "2001:db8::/32, ::/0". | string | IPv6 traffic is only allowed from sources within these IP address ranges. Use IPv6 CIDR notation. For gateway only - all ports are allowed. | "" | No |
| network_sctp_ipv6_source_ranges | Source IPv6 ranges for SCTP traffic. For multiple ranges split them by a comma e.g. "2001:db8::/32, ::/0". | string | IPv6 traffic is only allowed from sources within these IP address ranges. Use IPv6 CIDR notation. For gateway only - all ports are allowed. | "" | No |
| network_esp_ipv6_source_ranges | Source IPv6 ranges for ESP traffic. For multiple ranges split them by a comma e.g. "2001:db8::/32, ::/0". | string | IPv6 traffic is only allowed from sources within these IP address ranges. Use IPv6 CIDR notation. For gateway only. | "" | No |
| boot_disk_type | Disk type. | string | SSD Persistent Disk;<br/>standard-Persistent Disk;<br/>Storage space is much less expensive for a standard persistent disk. An SSD persistent disk is better for random IOPS or streaming throughput with low latency. [Learn more](https://cloud.google.com/compute/docs/disks/?hl=en_US&_ga=2.66020774.-962483654.1585043745#overview_of_disk_types) | SSD Persistent Disk | No |
| boot_disk_size | Disk size in GB. | number | Persistent disk performance is tied to the size of the persistent disk volume. You are charged for the actual amount of provisioned disk space. [Learn more](https://cloud.google.com/compute/docs/disks/?hl=en_US&_ga=2.232680471.-962483654.1585043745#pdperformance) | 200 | No |
| boot_disk_kms_key | Cloud KMS CryptoKey resource ID for boot disk encryption. | string | `projects/PROJECT/locations/LOCATION/keyRings/KEY_RING/cryptoKeys/KEY` | "" | No |
| generate_password | Automatically generate an administrator password. | boolean | true; <br/>false; | false | No |
| allow_upload_download | Allow download from/upload to Check Point. | boolean | true; <br/>false; | true | No |
| post_install_script_paths | Local script paths. | list(string) | Local paths | `[]` | No |
| post_install_script_timeout | Maximum runtime per script in seconds (1-86400). | number | 1-86400 | `300` | No |
| enable_monitoring | Enable Stackdriver monitoring. | boolean | true; <br/>false; | false | No |
| nic_type | NIC type for network interfaces. Auto-detects based on OS version: GVNIC for R82.20+, VIRTIO_NET for older. Set to 'VIRTIO_NET' to force VirtIO. | string | "GVNIC";<br/>"VIRTIO_NET"; | "" | No |
| admin_shell | Change the admin shell to enable advanced command line configuration. | string | /etc/cli.sh;<br/>/bin/bash;<br/>/bin/csh;<br/>/bin/tcsh; | /etc/cli.sh | No |
| public_ssh_key | Public SSH key for the user 'admin' - The SSH public key for SSH authentication to the instances. Leave this field blank to use all project-wide pre-configured SSH keys. | string | A valid public ssh key. | "" | No |
| maintenance_mode_password | Maintenance mode password hash, relevant only for R81.20 and higher versions, to generate a password hash use the command 'grub2-mkpasswd-pbkdf2' on Linux and paste it here. | string | N/A | "" | No |
| sic_key | The Secure Internal Communication one time secret used to set up trust between the single gateway object and the management server. | string | At least 8 alpha numeric characters.<br/>If SIC is not provided and needed, a key will be automatically generated | "" | No |
| smart_1_cloud_token | Smart-1 Cloud token to connect this Gateway to Check Point's Security Management as a Service. <br/><br/> Follow these instructions to quickly connect this gateway to Smart-1 Cloud - [SK180501](https://supportcenter.checkpoint.com/supportcenter/portal?eventSubmit_doGoviewsolutiondetails=&solutionid=sk180501) <br/><br/> Copy only the token value from the Smart-1 Cloud portal, without the command prefix (e.g., `set security-gateway cloud-mgmt-service on auth-token`). The token should be the alphanumeric string only. | string | A valid token copied from the Connect Gateway screen in Smart-1 Cloud portal. | "" | No |
| management_gui_client_network | Allowed GUI clients. | string | A valid IPv4 network CIDR (e.g. 0.0.0.0/0). | 0.0.0.0/0 | No |
| num_additional_networks | Number of additional network interfaces. | number | A number in the range 1 - 7.<br/>Multiple network interfaces deployment is described in [sk121637 - Deploy a CloudGuard for GCP with Multiple Network Interfaces](https://supportcenter.checkpoint.com/supportcenter/portal?eventSubmit_doGoviewsolutiondetails=&solutionid=sk121637) | 0 | No |
| external_ip | External IP address type. | string | static;<br/>ephemeral;<br/>An external IP address associated with this instance. Selecting "none" will result in the instance having no external internet access. [Learn more](https://cloud.google.com/compute/docs/ip-addresses/reserve-static-external-ip-address?_ga=2.259654658.-962483654.1585043745) | static | No |
| internal_network1_name | 1st internal network ID in the chosen zone. The network determines what network traffic the instance can access. If you have specified a CIDR block at var.internal_network1_cidr, this network name will not be used.| string | Available network in the chosen zone | N/A | No |
| internal_network1_subnetwork_name | 1st internal subnet ID in the chosen network. Assigns the instance an IPv4 address from the subnetwork’s range. If you have specified a CIDR block at var.internal_network1_cidr, this subnetwork will not be used. Instances in different subnetworks can communicate with each other using their internal IPs as long as they belong to the same network. | string | Available subNetwork in the chosen zone. | N/A | No |
| internal_network1_cidr | The range of internal addresses that are owned by this subnetwork, only IPv4 is supported (e.g. "10.0.0.0/8" or "192.168.0.0/16"). | string | N/A| N/A | No |
| internal_network1_ipv6_ula | The IPv6 ULA range for the 1st internal network. Recommended to keep empty - GCP will auto-generate when ip_stack_type is IPV4_IPV6. If specified, must be a valid /48 ULA range within fd20::/20 (fd20:0000:0000::/48 to fd20:0fff:ffff::/48). | string | fd20:0xxx:xxxx::/48 | "" | No |
| internal_network1_project | The project ID where the 1st internal network/subnetwork reside (shared VPC host). Empty -> same as provider project. | string | N/A | "" | No |
| internal_network2_ipv6_ula | The IPv6 ULA range for the 2nd internal network. Recommended to keep empty - GCP will auto-generate when ip_stack_type is IPV4_IPV6. If specified, must be a valid /48 ULA range within fd20::/20. | string | fd20:0xxx:xxxx::/48 | "" | No |
| internal_network3_ipv6_ula | The IPv6 ULA range for the 3rd internal network. Recommended to keep empty - GCP will auto-generate when ip_stack_type is IPV4_IPV6. If specified, must be a valid /48 ULA range within fd20::/20. | string | fd20:0xxx:xxxx::/48 | "" | No |
| internal_network4_ipv6_ula | The IPv6 ULA range for the 4th internal network. Recommended to keep empty - GCP will auto-generate when ip_stack_type is IPV4_IPV6. If specified, must be a valid /48 ULA range within fd20::/20. | string | fd20:0xxx:xxxx::/48 | "" | No |
| internal_network5_ipv6_ula | The IPv6 ULA range for the 5th internal network. Recommended to keep empty - GCP will auto-generate when ip_stack_type is IPV4_IPV6. If specified, must be a valid /48 ULA range within fd20::/20. | string | fd20:0xxx:xxxx::/48 | "" | No |
| internal_network6_ipv6_ula | The IPv6 ULA range for the 6th internal network. Recommended to keep empty - GCP will auto-generate when ip_stack_type is IPV4_IPV6. If specified, must be a valid /48 ULA range within fd20::/20. | string | fd20:0xxx:xxxx::/48 | "" | No |
| internal_network7_ipv6_ula | The IPv6 ULA range for the 7th internal network. Recommended to keep empty - GCP will auto-generate when ip_stack_type is IPV4_IPV6. If specified, must be a valid /48 ULA range within fd20::/20. | string | fd20:0xxx:xxxx::/48 | "" | No |
| management_interface | Management Interface - Security Gateways in GCP can be managed by an ephemeral public IP or using the private IP of the internal interface (eth1). | string | Ephemeral Public IP (eth0)<br/> Private IP (eth1) | Ephemeral Public IP (eth0) | No |

## Outputs

This module provides outputs for networks, firewall rules, IP addresses, and security credentials.

### Adding Outputs to Your Configuration

Module outputs must be defined in your `main.tf` to be accessible. Add output blocks **after** the module call.

To see detailed output, define individual outputs for the specific values you need. Reference the [Available Outputs](#available-outputs) table below to see all available outputs.

**Example:**

```hcl
output "external_ip" {
  value       = module.example_module.external_ip
  description = "External IP address"
}

output "admin_password" {
  value       = module.example_module.admin_password
  description = "Admin password"
  sensitive   = true  # Mark sensitive outputs
}
```
> **Important:** Sensitive outputs (marked with 🔒 in the table below) **require** `sensitive = true` or deployment will fail. Non-sensitive outputs display their values in full.

### Viewing Outputs

After `terraform apply`, outputs are displayed automatically. View them anytime using:

```bash
terraform output                    # View all outputs
terraform output external_network   # View specific output
terraform output -json              # View in JSON format (including sensitive values)
```

### Available Outputs

| Category | Output Name | Description |
|----------|-------------|-------------|
| **Networks** | `network` | External network name (if created) |
| | `subnetwork` | External subnetwork name (if created) |
| | `int_network1_new_created_network` | 1st internal network name |
| | `int_network1_new_created_subnet` | 1st internal subnetwork name |
| | `int_network2_new_created_network` through `int_network7_new_created_network` | 2nd-7th internal network names |
| | `int_network2_new_created_subnet` through `int_network7_new_created_subnet` | 2nd-7th internal subnetwork names |
| **Firewall Rules** | `network_icmp_firewall_rules` | ICMP firewall rule names |
| | `network_tcp_firewall_rules` | TCP firewall rule names |
| | `network_udp_firewall_rules` | UDP firewall rule names |
| | `network_sctp_firewall_rules` | SCTP firewall rule names |
| | `network_esp_firewall_rules` | ESP firewall rule names |
| **IP Addresses** | `external_ip` | External IPv4 address of the gateway |
| **Security** | `admin_password` 🔒 | Auto-generated admin password (when `generate_password = true`) |
| | `sic_key` 🔒 | SIC key used for gateway configuration |
| **Configuration** | `source_image` | The image used for deployment |
| | `nic_type` | The NIC type used for network interfaces (GVNIC or VIRTIO_NET) |

**Note:** Internal network outputs are available based on the `num_additional_networks` variable (0-7). For example, if `num_additional_networks = 2`, you can access `int_network1_*` and `int_network2_*` outputs.

## Post-install scripts

`post_install_script_paths` accepts local script paths; URLs are not supported. Paths can be
absolute, relative to your Terraform configuration, or use `../` or `~/`.

Unlike AWS/Azure inline scripts, GCP accepts local files for execution after configuration.

Scripts run after CloudGuard configuration, in list order, and remain in `/var/tmp/post_install_scripts`.
Script contents are visible in instance metadata and Terraform state. **Do not include secrets or credentials;
Base64 encoding does not protect them.**

Scripts run sequentially with a 300-second timeout each, configurable with `post_install_script_timeout`.
Failures are logged in `/opt/CPcge/log/boot.log`; remaining scripts run before Gaia reports the failure.

Encoded script budget: **200 KiB**, including the wrapper and encoding overhead.

```hcl
post_install_script_paths = ["scripts/setup.sh", "/opt/scripts/configure.sh", "~/scripts/finalize.sh"]
```
