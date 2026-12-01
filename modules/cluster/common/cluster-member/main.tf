resource "google_compute_address" "member_ip_address" {
  count = local.deploy_with_public_ips
  name = "${var.member_name}-address"
  region = var.region
}

resource "google_compute_instance" "cluster_member" {
  name = var.member_name
  description = "CloudGuard Highly Available Security Cluster"
  zone = var.zone
  tags = ["checkpoint-gateway", "${var.prefix}-member"]
  machine_type = var.machine_type
  can_ip_forward = true

  lifecycle {
    # The HA daemon manages the cluster public IP attachments on nic0.
    ignore_changes = [network_interface[0].access_config]
  }

  boot_disk {
    kms_key_self_link = var.boot_disk_kms_key
    auto_delete = true
    device_name = "${var.prefix}-boot"

    initialize_params {
      size = var.disk_size
      type = local.disk_type_condition
      image = startswith(var.image_name, "projects/") ? var.image_name : "checkpoint-public/${var.image_name}"
    }
  }

  network_interface {
    network = var.cluster_network[0]
    subnetwork = var.cluster_network_subnetwork[0]
    nic_type = var.nic_type
  }
  
  network_interface {
    network = var.mgmt_network[0]
    subnetwork = var.mgmt_network_subnetwork[0]
    nic_type = var.nic_type
    dynamic "access_config" {
      for_each = local.deploy_with_public_ips == 1 ? [1] : []
      content {
        nat_ip = google_compute_address.member_ip_address[0].address
      }
    }
  }
  
  dynamic "network_interface" {
    for_each = var.num_internal_networks >= 1 ? [
      1] : []
    content {
      network = var.internal_network1_network[0]
      subnetwork = var.internal_network1_subnetwork[0]
      nic_type = var.nic_type
    }
  }
  
  dynamic "network_interface" {
    for_each = var.num_internal_networks >= 2 ? [
      1] : []
    content {
      network = var.internal_network2_network[0]
      subnetwork = var.internal_network2_subnetwork[0]
      nic_type = var.nic_type
    }
  }
  
  dynamic "network_interface" {
    for_each = var.num_internal_networks >= 3 ? [
      1] : []
    content {
      network = var.internal_network3_network[0]
      subnetwork = var.internal_network3_subnetwork[0]
      nic_type = var.nic_type
    }
  }
  
  dynamic "network_interface" {
    for_each = var.num_internal_networks >= 4 ? [
      1] : []
    content {
      network = var.internal_network4_network[0]
      subnetwork = var.internal_network4_subnetwork[0]
      nic_type = var.nic_type
    }
  }
  
  dynamic "network_interface" {
    for_each = var.num_internal_networks >= 5 ? [
      1] : []
    content {
      network = var.internal_network5_network[0]
      subnetwork = var.internal_network5_subnetwork[0]
      nic_type = var.nic_type
    }
  }
  
  dynamic "network_interface" {
    for_each = var.num_internal_networks == 6 ? [
      1] : []
    content {
      network = var.internal_network6_network[0]
      subnetwork = var.internal_network6_subnetwork[0]
      nic_type = var.nic_type
    }
  }

  service_account {  
    scopes = [
      "https://www.googleapis.com/auth/monitoring.write",
      "https://www.googleapis.com/auth/compute",
      "https://www.googleapis.com/auth/cloudruntimeconfig"]
  }

  metadata = local.admin_SSH_key_condition ? {
    instanceSSHKey = var.admin_SSH_key
    adminPasswordSourceMetadata = var.generate_password ? var.generated_admin_password : ""
  } : { adminPasswordSourceMetadata = var.generate_password ? var.generated_admin_password : "" }

  metadata_startup_script = templatefile("${path.module}/../startup-script.sh", {
    // script's arguments
    post_install_scripts_write_files = var.post_install_scripts_write_files
    post_install_scripts_runcmd = var.post_install_scripts_runcmd
    generatePassword = var.generate_password
    config_url = "https://runtimeconfig.googleapis.com/v1beta1/projects/${var.project}/configs/${var.prefix}-config"
    config_path = "projects/${var.project}/configs/${var.prefix}-config"
    sicKey = var.sic_key
    allowUploadDownload = var.allow_upload_download
    templateName = "cluster_tf"
    templateVersion = "1.0.13"
    templateType = "terraform"
    mgmtNIC = ""
    hasInternet = "true"
    enableMonitoring = var.enable_monitoring
    shell = var.admin_shell
    installation_type = "Cluster"
    computed_sic_key = ""
    managementGUIClientNetwork = ""
    primary_cluster_address_name = var.primary_cluster_address_name
    secondary_cluster_address_name = var.secondary_cluster_address_name
    managementNetwork = var.management_network
    numAdditionalNICs = var.num_internal_networks
    smart_1_cloud_token = "${var.member_name}" == "${var.prefix}-member-a" ? var.smart_1_cloud_token_a : var.smart_1_cloud_token_b
    name = var.member_name
    zoneConfig = var.zone
    region = var.region
    os_version = var.os_version
    maintenance_mode_password_hash = var.maintenance_mode_password_hash
  })
}
