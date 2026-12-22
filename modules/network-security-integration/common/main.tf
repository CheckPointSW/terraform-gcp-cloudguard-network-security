locals{
    # Preserve the previous omitted labels argument when the feature is unused.
    resource_labels = length(var.labels) == 0 ? null : var.labels
    mgmt_nic_condition = var.management_nic == "Ephemeral Public IP (eth0)" ? true : false
    mgmt_nic_ip_address_condition = local.mgmt_nic_condition ? "x-chkp-ip-address--public" : "x-chkp-ip-address--private"
    mgmt_nic_interface_condition = "x-chkp-management-interface--eth0"
    admin_SSH_key_condition = var.admin_SSH_key != "" ? true : false
    disk_type_condition = (
      var.disk_type == "SSD Persistent Disk" || var.disk_type == "pd-ssd" ? "pd-ssd" :
      var.disk_type == "Standard Persistent Disk" || var.disk_type == "pd-standard" ? "pd-standard" :
      var.disk_type == "Hyperdisk Balanced" || var.disk_type == "hyperdisk-balanced" ? "hyperdisk-balanced" :
      var.disk_type
    )
    service_nic_interface_undefined = "x-chkp-topology-eth1--undefined"
}

resource "random_string" "generated_password" {
  length = 12
  special = false
}
resource "random_password" "sensitive_generated_password" {
  count = var.generate_password && var.use_sensitive_password_generator ? 1 : 0
  length = 12
  special = false

  lifecycle {
    # Password imports set special=true; keep the imported value during migration.
    ignore_changes = [special]
  }
}
resource "random_string" "random_string" {
  length = 5
  special = false
  upper = false
  keepers = {}
}
resource "google_compute_instance_template" "instance_template" {
  labels = local.resource_labels
  # Each immutable-template replacement needs a new name while the MIG uses the old one.
  name_prefix = substr("${var.prefix}-tmplt-", 0, 37)
  machine_type = var.machine_type
  can_ip_forward = true

  lifecycle {
    create_before_destroy = true
    # Keep existing fixed-name templates until a real configuration change requires replacement.
    ignore_changes = [name_prefix]
  }


  disk {
    dynamic "disk_encryption_key" {
      for_each = var.boot_disk_kms_key == null ? [] : [var.boot_disk_kms_key]
      content {
        kms_key_self_link = disk_encryption_key.value
      }
    }

    source_image = "checkpoint-public/${var.image_name}"
    auto_delete = true
    boot = true
    device_name = "${var.prefix}-boot-${random_string.random_string.result}"
    disk_type = local.disk_type_condition
    disk_size_gb = var.disk_size
    mode = "READ_WRITE"
    type = "PERSISTENT"
  }

  network_interface {
    network = var.mgmt_network[0]
    subnetwork = var.mgmt_subnetwork[0]
    stack_type = "IPV4_ONLY"
    nic_type = var.nic_type
    dynamic "access_config" {
      for_each = local.mgmt_nic_condition ? [
        1] : []
      content {
        network_tier = local.mgmt_nic_condition ? "PREMIUM" : "STANDARD"
      }
    }
  }

  network_interface {
    network = var.security_network[0]
    subnetwork = var.security_subnetwork[0]
    stack_type = "IPV4_ONLY"
    nic_type = var.nic_type
  }

  scheduling {
    automatic_restart = true
    on_host_maintenance = "MIGRATE"
    preemptible = false
  }

  service_account {
    email = "default"
    scopes = concat(var.enable_cloud_platform_scope ? ["https://www.googleapis.com/auth/cloud-platform"] : [], [
      "https://www.googleapis.com/auth/devstorage.read_only",
      "https://www.googleapis.com/auth/logging.write",
      "https://www.googleapis.com/auth/monitoring.write",
      "https://www.googleapis.com/auth/pubsub",
      "https://www.googleapis.com/auth/service.management.readonly",
      "https://www.googleapis.com/auth/servicecontrol",
      "https://www.googleapis.com/auth/trace.append"])
  }
  tags = [
    format("x-chkp-management--%s", var.management_name),
    format("x-chkp-template--%s", var.configuration_template_name),
    "checkpoint-gateway",
    local.mgmt_nic_ip_address_condition,
    local.mgmt_nic_interface_condition,
    local.service_nic_interface_undefined,
    "x-chkp-ip-version--ipv4-only"
    ]

  metadata = merge(local.admin_SSH_key_condition ? {
    serial-port-enable = "true"
    instanceSSHKey = var.admin_SSH_key
    adminPasswordSourceMetadata = var.generate_password ?random_string.generated_password.result : ""
  } : {
    serial-port-enable = "true"
    adminPasswordSourceMetadata = var.generate_password?random_string.generated_password.result : ""
  }, {
    for password in random_password.sensitive_generated_password :
    "adminPasswordSourceMetadata" => sensitive(password.result)
  })

  metadata_startup_script = templatefile("${path.module}/startup-script.sh", {
    // script's arguments
    post_install_scripts_write_files = var.post_install_scripts_write_files
    post_install_scripts_runcmd      = var.post_install_scripts_runcmd
    generatePassword = var.generate_password
    config_url = ""
    config_path = ""
    sicKey = ""
    allowUploadDownload = var.allow_upload_download
    templateName = var.ip_stack_type == "IPV4_IPV6" ? "network_security_integration_tf_dual_stack" : "network_security_integration_tf"
    templateVersion = "1.0.13"
    templateType = "terraform"
    mgmtNIC = var.management_nic
    hasInternet = "false"
    enableMonitoring = var.enable_monitoring
    shell = var.admin_shell
    installation_type = "Network Security Integration"
    computed_sic_key = var.sic_key
    managementGUIClientNetwork = ""
    primary_cluster_address_name = ""
    secondary_cluster_address_name = ""
    secondary_cluster_address_name = ""
    managementNetwork = ""
    numAdditionalNICs = ""
    smart_1_cloud_token = ""
    name = ""
    zoneConfig = ""
    region = ""
    os_version = var.os_version
    maintenance_mode_password_hash = var.maintenance_mode_password_hash
    ipv6_enabled = var.ip_stack_type != "IPV4_ONLY"
  })
}
resource "google_compute_region_instance_group_manager" "instance_group_manager" {
  distribution_policy_zones = var.distribution_policy_zones
  region = var.region
  name = "${var.prefix}-igm-${random_string.random_string.result}"
  version {
    instance_template = google_compute_instance_template.instance_template.id
    name = "${var.prefix}-tmplt"
  }
  base_instance_name = "${var.prefix}-${random_string.random_string.result}"

  lifecycle {
    ignore_changes = [distribution_policy_zones]
  }
}
resource "google_compute_region_autoscaler" "autoscaler" {
  region = var.region
  name = "${var.prefix}-autoscaler-${random_string.random_string.result}"
  target = google_compute_region_instance_group_manager.instance_group_manager.id

  autoscaling_policy {
    max_replicas = var.instances_max_group_size
    min_replicas = var.instances_min_group_size
    cooldown_period = 300

    cpu_utilization {
      target = var.cpu_usage/100
    }
  }
}

module "load_balancer" {
  enable_health_check_logging = var.enable_health_check_logging
  source = "../../common/internal-load-balancer"
  project = var.project
  prefix = var.prefix
  network = var.security_network[0]
  subnetwork = var.security_subnetwork[0]
  region = var.region
  protocol = "UDP"
  ip_protocol = "UDP"
  ports = [6081]
  instance_group = google_compute_region_instance_group_manager.instance_group_manager.instance_group
  intercept_deployment_zones = var.intercept_deployment_zones
  connection_draining_timeout = var.connection_draining_timeout
}

resource "google_network_security_intercept_deployment_group" "network_security_intercept_deployment_group" {
  labels                        = local.resource_labels
  project                       = var.project
  intercept_deployment_group_id = "${var.prefix}-intercept-deployment-group"
  location                      = "global"
  network                       = var.security_network[0]
}

resource "google_network_security_intercept_deployment" "network_security_intercept_deployment" {
  labels                     = local.resource_labels
  for_each                   = toset(var.intercept_deployment_zones)
  intercept_deployment_id    = "${var.prefix}-intercept-deployment-${each.key}"
  location                   = each.key
  project                    = var.project
  forwarding_rule            = module.load_balancer.forwarding_rule[each.key]
  intercept_deployment_group = google_network_security_intercept_deployment_group.network_security_intercept_deployment_group.id
}
