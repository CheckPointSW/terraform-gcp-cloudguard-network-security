# Check Point CloudGuard IaaS Network Security Integration - Terraform Template

# --- Google Provider ---
variable "project" {
  type = string
  description = "Personal project id. The project indicates the default GCP project all of your resources will be created in."
  default = ""
  validation {
    condition = can(regex("^[a-z][a-z0-9-]{4,28}[a-z0-9]$", var.project)) && length(var.project) >= 6 && length(var.project) <= 30
    error_message = "The project ID must be 6-30 characters long, start with a letter, and can only include lowercase letters, numbers, hyphenst and cannot end with a hyphen."
  }
}


# --- Check Point---
variable "prefix" {
  type = string
  description = "(Optional) Resources name prefix"
  default = "chkp-tf-nsi"
}
variable "license" {
  type = string
  description = "Checkpoint license (BYOL or PAYG)."
  default = "BYOL"
}
variable "source_image" {
  type = string
  description = "The custom source image to use. Leave empty or set to 'latest' to use os_version and license to select image."
  default = ""
}
variable "os_version" {
  type = string
  description = "GAIA OS version"
  default = "R8210"
}
variable "management_nic" {
  type = string
  description = "Management Interface - Autoscaling Security Gateways in GCP can be managed by the ephemeral public IP or by the private IP of the Management interface (eth0)."
  default = "Ephemeral Public IP (eth0)"
  validation {
    condition = contains(["Ephemeral Public IP (eth0)", "Private IP (eth0)"], var.management_nic)
    error_message = "Allowed values for management_nic are 'Ephemeral Public IP (eth0)', 'Private IP (eth0)'"
  }
}
variable "management_name" {
  type = string
  description = "The name of the Security Management Server as appears in autoprovisioning configuration. (Please enter a valid Security Management name including ascii characters only)"
  default = "tf-checkpoint-management"
}
variable "configuration_template_name" {
  type = string
  description = "Specify the provisioning configuration template name (for autoprovisioning). (Please enter a valid autoprovisioing configuration template name including ascii characters only)"
  default = "tf-asg-autoprov-tmplt"
}
variable "generate_password" {
  type = bool
  description = "Automatically generate an administrator password"
  default = false
}
variable "admin_SSH_key" {
  type = string
  description = "(Optional) The SSH public key for SSH authentication to the MIG instances. Leave this field blank to use all project-wide pre-configured SSH keys."
  default = ""
}
variable "maintenance_mode_password_hash" {
  description = "Maintenance mode password hash, relevant only for R81.20 and higher versions"
  type = string
  default = ""
  sensitive = true
}
variable "admin_shell" {
  type = string
  description = "Change the admin shell to enable advanced command line configuration."
  default = "/etc/cli.sh"
  validation {
    condition     = contains(["/etc/cli.sh", "/bin/bash", "/bin/tcsh", "/bin/csh"], var.admin_shell)
    error_message = "Valid shells are '/etc/cli.sh', '/bin/bash', '/bin/tcsh', '/bin/csh'"
  }
}
variable "allow_upload_download" {
  type = bool
  description = "Automatically download Blade Contracts and other important data. Improve product experience by sending data to Check Point"
  default = true
}

variable "sic_key" {
  type = string
  description ="The Secure Internal Communication one time secret used to set up trust between the gatewayes objects and the management server"
  default = ""
  sensitive = true
  validation {
    condition = can(regex("^[a-z0-9A-Z]{8,30}$", var.sic_key))
    error_message = "Only alphanumeric characters are allowed, and the value must be 8-30 characters long."
  }
}

# --- Networking ---
data "google_compute_regions" "available_regions" {
}
variable "region" {
  type = string
  default = "us-central1"
}

data "google_compute_zones" "available_zones" {
  region = var.region
}

# Keep available_zones unfiltered: explicit-zone validation checks regional membership.
data "google_compute_zones" "up_zones" {
  count  = var.intercept_all_zones ? 1 : 0
  region = var.region
  status = "UP"

  lifecycle {
    postcondition {
      condition     = length(self.names) > 0
      error_message = "The selected region has no UP zones available for interception."
    }
  }
}

variable "intercept_all_zones" {
  type = bool
  description = "Deploy the network security intercept across all UP zones in the region. When false, scope intercept to intercept_deployment_zones. In all-zones mode the zone set is resolved at apply time; a zone added to the region after the last apply is intercepted on the next 'terraform apply'."
  default = false
}

variable "intercept_deployment_zones" {
  type = list(string)
  description = "The list of zones for which a network security intercept deployment will be deployed. The zones must be in the same region as the deployment. Required when intercept_all_zones is false; ignored when true."
  default = []
  nullable = false
  validation {
    condition = var.intercept_all_zones || length(var.intercept_deployment_zones) > 0
    error_message = "When intercept_all_zones is false, intercept_deployment_zones must contain at least one zone."
  }
  validation {
    condition = length([
      for zone in var.intercept_deployment_zones :
      zone if contains(data.google_compute_zones.available_zones.names, zone)
    ]) == length(var.intercept_deployment_zones)
    error_message = "One or more specified zones are not available in the selected region ${var.region}. Please choose zones within this region."
  }
}

variable "mgmt_network_cidr" {
  type = string
  description = "The range of external addresses that are owned by this network, only IPv4 is supported (e.g. \"10.0.0.0/8\" or \"192.168.0.0/16\")."
  default = ""
}

variable "security_network_cidr" {
  type = string
  description = "The range of internal addresses that are owned by this network, only IPv4 is supported (e.g. \"10.0.0.0/8\" or \"192.168.0.0/16\")."
  default = ""
}

variable "security_network_mtu" {
  type = number
  description = "(Optional) MTU in bytes of the security VPC network and its instance interfaces. Applies only when a new security network is created (security_network_cidr is set); changing it later has no effect. Must be at least the consumer VPC MTU + 396 bytes for GENEVE encapsulation."
  default = 1856
  nullable = false
  validation {
    condition = floor(var.security_network_mtu) == var.security_network_mtu && var.security_network_mtu >= 1300 && var.security_network_mtu <= 8896
    error_message = "security_network_mtu must be a whole number between 1300 and 8896 (inclusive)."
  }
}

variable "mgmt_network_icmp_traffic" {
  type = string
  description = "(Optional) Source IP ranges for ICMP traffic to the Management VPC - Traffic is only allowed from sources within these IP address ranges. Use CIDR notation when entering ranges. For multiple ranges use comma separation e.g., \"10.0.0.0/8, 192.168.0.0/16\". Leave empty to disable ICMP traffic."
  default = ""
}
variable "mgmt_network_tcp_traffic" {
  type = string
  description = "(Optional) Source IP ranges for TCP traffic to the Management VPC - Traffic is only allowed from sources within these IP address ranges. Use CIDR notation when entering ranges. For multiple ranges use comma separation e.g., \"10.0.0.0/8, 192.168.0.0/16\". Leave empty to disable TCP traffic."
  default = ""
}
variable "mgmt_network_udp_traffic" {
  type = string
  description = "(Optional) Source IP ranges for UDP traffic to the Management VPC - Traffic is only allowed from sources within these IP address ranges. Use CIDR notation when entering ranges. For multiple ranges use comma separation e.g., \"10.0.0.0/8, 192.168.0.0/16\". Leave empty to disable UDP traffic."
  default = ""
}
variable "mgmt_network_sctp_traffic" {
  type = string
  description = "(Optional) Source IP ranges for SCTP traffic to the Management VPC - Traffic is only allowed from sources within these IP address ranges. Use CIDR notation when entering ranges. For multiple ranges use comma separation e.g., \"10.0.0.0/8, 192.168.0.0/16\". Leave empty to disable SCTP traffic."
  default = ""
}
variable "mgmt_network_esp_traffic" {
  type = string
  description = "(Optional) Source IP ranges for ESP traffic to the Management VPC - Traffic is only allowed from sources within these IP address ranges. Use CIDR notation when entering ranges. For multiple ranges use comma separation e.g., \"10.0.0.0/8, 192.168.0.0/16\". Leave empty to disable ESP traffic."
  default = ""
}

# --- Instance Configuration ---
variable "machine_type" {
  type = string
  default = "n2-standard-4"
}
variable "cpu_usage" {
  type = number
  description = "Target CPU usage (%) - Autoscaling adds or removes instances in the group to maintain this level of CPU usage on each instance."
  default = 60
}
resource "null_resource" "cpu_usage_validation" {
  // Will fail if var.cpu_usage is less than 10 or more than 90
  count = var.cpu_usage >= 10 && var.cpu_usage <= 90 ? 0 : "variable cpu_usage must be a number between 10 and 90"
}
variable "instances_min_group_size" {
  type = number
  description = "The minimal number of instances"
  default = 2
}
variable "instances_max_group_size" {
  type = number
  description = "The maximal number of instances"
  default = 10
}
variable "mgmt_network_name" {
  type = string
  description = "The network determines what network traffic the instance can access"
  default = ""
}
variable "mgmt_subnetwork_name" {
  type = string
  description = "Assigns the instance an IPv4 address from the subnetwork's range. Instances in different subnetworks can communicate with each other using their internal IPs as long as they belong to the same network."
}
variable "security_network_name" {
  type = string
  description = "The network determines what network traffic the instance can access"
}
variable "security_subnetwork_name" {
  type = string
  description = "Assigns the instance an IPv4 address from the subnetwork's range. Instances in different subnetworks can communicate with each other using their internal IPs as long as they belong to the same network."
}
variable "disk_type" {
  type = string
  description = "Storage space is much less expensive for a standard Persistent Disk. An SSD Persistent Disk is better for random IOPS or streaming throughput with low latency."
  default = "SSD Persistent Disk"
  validation {
    condition = contains(["SSD Persistent Disk", "Standard Persistent Disk", "Hyperdisk Balanced", "hyperdisk-balanced"], var.disk_type)
    error_message = "Allowed values for diskType are : 'SSD Persistent Disk' , 'Standard Persistent Disk' , 'Hyperdisk Balanced'"
  }
}
variable "disk_size" {
  type = number
  description = "Disk size in GB - Persistent disk performance is tied to the size of the persistent disk volume. You are charged for the actual amount of provisioned disk space."
  default = 200
}
variable "enable_monitoring" {
  type = bool
  description = "Enable Stackdriver monitoring"
  default = false
}
variable "connection_draining_timeout" {
    type = number
    description = "The time, in seconds, that the load balancer waits for active connections to complete before fully removing an instance from the backend group. The default value is 300 seconds."
    default = 300
}

# IPv6 Dual Stack Support
variable "ip_stack_type" {
  description = "The stack type for the networks (IPV4_ONLY, IPV4_IPV6)"
  type        = string
  default     = "IPV4_ONLY"
  validation {
    condition     = contains(["IPV4_ONLY", "IPV4_IPV6"], var.ip_stack_type)
    error_message = "The ip_stack_type must be either IPV4_ONLY or IPV4_IPV6."
  }
}

variable "nic_type" {
  type        = string
  description = "NIC type for network interfaces. Default (empty) auto-detects based on OS version: GVNIC for R82.20+, VIRTIO_NET for older versions. Set to 'VIRTIO_NET' to force VirtIO."
  default     = ""
}

variable "boot_disk_kms_key" {
  description = "Cloud KMS CryptoKey resource ID for boot disk encryption. Leave empty for Google-managed encryption."
  type        = string
  default     = ""
  nullable    = true

  validation {
    condition     = var.boot_disk_kms_key == null || var.boot_disk_kms_key == "" || can(regex("^projects/([a-z][a-z0-9-]{4,28}[a-z0-9]|[0-9]+)/locations/[a-z][a-z0-9-]*/keyRings/[A-Za-z0-9_-]{1,63}/cryptoKeys/[A-Za-z0-9_-]{1,63}$", var.boot_disk_kms_key))
    error_message = "boot_disk_kms_key must be null, empty, or a Cloud KMS CryptoKey resource ID: projects/PROJECT/locations/LOCATION/keyRings/KEY_RING/cryptoKeys/KEY."
  }
}

variable "post_install_script_paths" {
  description = "Local script paths (absolute, caller-relative or home-relative)."
  type        = list(string)
  default     = []
  nullable    = false
}

variable "post_install_script_timeout" {
  description = "Maximum runtime per script in whole seconds (1-86400)."
  type        = number
  default     = 300
  nullable    = false

  validation {
    condition     = var.post_install_script_timeout >= 1 && var.post_install_script_timeout <= 86400 && floor(var.post_install_script_timeout) == var.post_install_script_timeout
    error_message = "post_install_script_timeout must be a whole number between 1 and 86400 seconds."
  }
}

variable "consumer_service_account_emails" {
  description = "Consumer service-account emails granted roles/networksecurity.interceptDeploymentExternalUser on this project. An empty list creates no grants."
  type        = list(string)
  default     = []
  nullable    = false

  validation {
    condition = alltrue([
      for email in var.consumer_service_account_emails : can(regex(
        "^([a-z][a-z0-9-]{4,28}[a-z0-9]@[a-z0-9-]+\\.iam|[0-9]+-compute@developer|[a-z][a-z0-9-]{4,28}[a-z0-9]@appspot)\\.gserviceaccount\\.com$",
        email
      ))
    ])
    error_message = "Each consumer must be a non-empty Google service-account email (user-managed, default Compute, or default App Engine)."
  }
}

variable "labels" {
  description = "Resource labels for gateway VMs and NSI intercept resources. Labels are separate from the module's provisioning and firewall network tags."
  type        = map(string)
  default     = {}
  nullable    = false

  validation {
    condition = length(var.labels) <= 64 && alltrue([
      for key, value in var.labels : try(
        length(key) >= 1 && length(key) <= 63 && key == lower(key) &&
        can(regex("^[\\p{L}][\\p{L}\\p{N}_-]*$", key)) &&
        length(value) <= 63 && value == lower(value) &&
        can(regex("^[\\p{L}\\p{N}_-]*$", value)),
        false
      )
    ])
    error_message = "Supply at most 64 labels: keys must start with a lowercase letter and contain 1-63 characters; values may be empty and contain at most 63 characters. Use lowercase letters, numbers, underscores or hyphens."
  }
}

variable "enable_iap_ssh_restriction" {
  description = "Restrict IPv4 SSH for all VMs tagged checkpoint-gateway in the selected management VPC to Google IAP, using allow priority 800 and deny priority 900. IAP access permissions must be configured separately."
  type        = bool
  default     = false
  nullable    = false
}

variable "enable_health_check_logging" {
  description = "Enable load-balancer backend health transition logs in Cloud Logging. Health checks remain enabled when false."
  type        = bool
  default     = false
  nullable    = false
}

variable "enable_cloud_platform_scope" {
  description = "Add the cloud-platform OAuth scope to gateway VMs using the default Compute service account. Existing IAM permissions still control API access."
  type        = bool
  default     = false
  nullable    = false
}

variable "use_sensitive_password_generator" {
  description = "Use random_password for generated administrator passwords. False preserves the existing IaaS generator and password. Enabling this on an existing deployment requires password migration to avoid rotation."
  type        = bool
  default     = false
  nullable    = false
}
