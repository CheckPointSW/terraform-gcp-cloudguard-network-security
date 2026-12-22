# Check Point CloudGuard IaaS Autoscaling - Terraform Template

# --- Google Provider ---
variable "labels" {
  description = "Labels supplied by the public NSI module for gateway and intercept resources."
  type        = map(string)
  default     = {}
  nullable    = false
}

variable "enable_health_check_logging" {
  description = "Forward backend health transition logging to the load-balancer helper."
  type        = bool
  default     = false
  nullable    = false
}

variable "enable_cloud_platform_scope" {
  description = "Add the cloud-platform OAuth scope to the gateway service account's existing scopes."
  type        = bool
  default     = false
  nullable    = false
}

variable "use_sensitive_password_generator" {
  description = "Use the optional sensitive password generator when generate_password is true."
  type        = bool
  default     = false
  nullable    = false
}

variable "project" {
  type = string
  description = "Personal project id. The project indicates the default GCP project all of your resources will be created in."
  default = ""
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
variable "image_name" {
  type = string
  description = "The NSI image name."
}
variable "os_version" {
  type = string
  description = "GAIA OS version."
  default = "R8210"
}
variable "management_nic" {
  type = string
  description = "Management Interface - Autoscaling Security Gateways in GCP can be managed by the ephemeral public IP or by the private IP of the Management interface (eth0)."
  default = "Ephemeral Public IP (eth0)"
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
variable "admin_SSH_key" {
  type = string
  description = "(Optional) The SSH public key for SSH authentication to the MIG instances. Leave this field blank to use all project-wide pre-configured SSH keys."
  default = ""
}
variable "generate_password" {
  type = bool
  description = "Automatically generate an administrator password"
  default = false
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
}

# --- Networking ---
data "google_compute_regions" "available_regions" {
}
variable "region" {
  type = string
  default = "us-central1"
}
variable "distribution_policy_zones" {
  type        = list(string)
  description = "Full zone list for the regional MIG."
  nullable    = false

  validation {
    condition     = length(var.distribution_policy_zones) > 0
    error_message = "Regional MIG placement requires at least one zone."
  }
}
variable "intercept_deployment_zones" {
  type = list(string)
  description = "The list of zones for which a network security intercept deployment will be deployed. The zones must be in the same region as the deployment."
}
variable "mgmt_network" {
  type = list(string)
  description = "The network determines what network traffic the instance can access"
  default = ["default"]
}
variable "mgmt_subnetwork" {
  type = list(string)
  description = "The subnetwork determines what network traffic the instance can access"
  default = ["default"]
}
variable "security_network" {
  type = list(string)
  description = "The network determines what network traffic the instance can access"
  default = ["default"]
}
variable "security_subnetwork" {
  type = list(string)
  description = "The subnetwork determines what network traffic the instance can access"
  default = ["default"]
}
variable "mgmt_network_icmp_traffic" {
  type = string
  description = "(Optional) Source IP ranges for ICMP traffic to the Management VPC - Traffic is only allowed from sources within these IP address ranges. Use CIDR notation when entering ranges. For multiple ranges use comma separation. Leave empty to disable ICMP traffic."
  default = ""
}
variable "mgmt_network_tcp_traffic" {
  type = string
  description = "(Optional) Source IP ranges for TCP traffic to the Management VPC - Traffic is only allowed from sources within these IP address ranges. Use CIDR notation when entering ranges. For multiple ranges use comma separation. Leave empty to disable TCP traffic."
  default = ""
}
variable "mgmt_network_udp_traffic" {
  type = string
  description = "(Optional) Source IP ranges for UDP traffic to the Management VPC - Traffic is only allowed from sources within these IP address ranges. Use CIDR notation when entering ranges. For multiple ranges use comma separation. Leave empty to disable UDP traffic."
  default = ""
}
variable "mgmt_network_sctp_traffic" {
  type = string
  description = "(Optional) Source IP ranges for SCTP traffic to the Management VPC - Traffic is only allowed from sources within these IP address ranges. Use CIDR notation when entering ranges. For multiple ranges use comma separation. Leave empty to disable SCTP traffic."
  default = ""
}
variable "mgmt_network_esp_traffic" {
  type = string
  description = "(Optional) Source IP ranges for ESP traffic to the Management VPC - Traffic is only allowed from sources within these IP address ranges. Use CIDR notation when entering ranges. For multiple ranges use comma separation. Leave empty to disable ESP traffic."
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
variable "disk_type" {
  type = string
  description = "Storage space is much less expensive for a standard Persistent Disk. An SSD Persistent Disk is better for random IOPS or streaming throughput with low latency."
  default = "SSD Persistent Disk"
}
variable "disk_size" {
  type = number
  description = "Disk size in GB - Persistent disk performance is tied to the size of the persistent disk volume. You are charged for the actual amount of provisioned disk space."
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
  description = "The NIC type for network interfaces. Computed by the common module based on OS version and nic_type setting."
  default     = null
}

variable "boot_disk_kms_key" {
  description = "Cloud KMS CryptoKey resource ID for boot disk encryption. Null uses Google-managed encryption."
  type        = string
  default     = null
  nullable    = true
}

variable "post_install_scripts_write_files" {
  description = "Post-install YAML entries to inject under write_files."
  type        = string
  default     = ""
  sensitive   = true
}

variable "post_install_scripts_runcmd" {
  description = "Post-install YAML entries to inject after cloud_config.py in runcmd."
  type        = string
  default     = ""
  sensitive   = true
}
