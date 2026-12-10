terraform {
  required_version = ">= 1.5.0"

  required_providers {
    yandex = {
      source  = "yandex-cloud/yandex"
      version = ">= 0.100.0"
    }
  }
}

provider "yandex" {
  cloud_id  = var.cloud_id
  folder_id = var.folder_id
  zone      = var.default_zone
}

locals {
  vpc_cidrs = [for node in values(var.nodes) : node.cidr]
}

data "yandex_compute_image" "ubuntu" {
  family = var.vm_image_family
}

resource "yandex_vpc_network" "main" {
  name        = "${var.environment_prefix}-vpc"
  description = "Isolated cloud network for Future 2.0 domain and data contours"
}

resource "yandex_vpc_gateway" "egress_nat" {
  name = "${var.environment_prefix}-nat-gw"

  shared_egress_gateway {}
}

resource "yandex_vpc_route_table" "private_egress" {
  name       = "${var.environment_prefix}-private-rt"
  network_id = yandex_vpc_network.main.id

  static_route {
    destination_prefix = "0.0.0.0/0"
    gateway_id         = yandex_vpc_gateway.egress_nat.id
  }
}

resource "yandex_vpc_subnet" "subnets" {
  for_each = var.nodes

  name           = "${var.environment_prefix}-subnet-${each.key}"
  description    = "Subnet for ${each.value.role} contour in ${each.value.zone}"
  zone           = each.value.zone
  network_id     = yandex_vpc_network.main.id
  v4_cidr_blocks = [each.value.cidr]
  route_table_id = each.value.public_nat ? null : yandex_vpc_route_table.private_egress.id
}

resource "yandex_vpc_security_group" "public" {
  name        = "${var.environment_prefix}-sg-public"
  description = "Public perimeter security group for API gateway, B2B ingress, and IAM"
  network_id  = yandex_vpc_network.main.id

  ingress {
    description    = "HTTPS ingress for clients, analysts, and B2B partners"
    protocol       = "TCP"
    port           = 443
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description    = "HTTP ingress for TLS redirect"
    protocol       = "TCP"
    port           = 80
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description    = "Administrative SSH access"
    protocol       = "TCP"
    port           = 22
    v4_cidr_blocks = var.ssh_allowed_cidrs
  }

  ingress {
    description    = "Internal VPC communication from private contours"
    protocol       = "ANY"
    from_port      = 0
    to_port        = 65535
    v4_cidr_blocks = local.vpc_cidrs
  }

  egress {
    description    = "Outbound traffic to internal subnets and external endpoints"
    protocol       = "ANY"
    from_port      = 0
    to_port        = 65535
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "yandex_vpc_security_group" "private" {
  name        = "${var.environment_prefix}-sg-private"
  description = "Private security group for domain microservices and data platform nodes"
  network_id  = yandex_vpc_network.main.id

  ingress {
    description       = "Traffic forwarded from public edge security group"
    protocol          = "ANY"
    from_port         = 0
    to_port           = 65535
    security_group_id = yandex_vpc_security_group.public.id
  }

  ingress {
    description       = "East-west traffic between private domain and data contours"
    protocol          = "ANY"
    from_port         = 0
    to_port           = 65535
    predefined_target = "self_security_group"
  }

  egress {
    description    = "Outbound traffic via VPC NAT gateway and internal subnets"
    protocol       = "ANY"
    from_port      = 0
    to_port        = 65535
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "yandex_compute_disk" "data" {
  for_each = var.nodes

  name = "${var.environment_prefix}-disk-${each.key}"
  zone = each.value.zone
  type = var.data_disk_type
  size = var.data_disk_size_gb

  labels = {
    project    = var.environment_prefix
    contour    = each.key
    role       = each.value.role
    managed_by = "terraform"
  }
}

resource "yandex_compute_instance" "vm" {
  for_each = var.nodes

  name                      = "${var.environment_prefix}-vm-${each.key}"
  hostname                  = "${var.environment_prefix}-vm-${each.key}"
  zone                      = each.value.zone
  platform_id               = var.vm_platform_id
  allow_stopping_for_update = true

  resources {
    cores         = var.vm_cores
    core_fraction = var.vm_core_fraction
    memory        = var.vm_memory_gb
  }

  scheduling_policy {
    preemptible = var.vm_preemptible
  }

  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      type     = var.boot_disk_type
      size     = var.boot_disk_size_gb
    }
  }

  secondary_disk {
    disk_id     = yandex_compute_disk.data[each.key].id
    device_name = "data-disk"
  }

  network_interface {
    subnet_id = yandex_vpc_subnet.subnets[each.key].id
    nat       = each.value.public_nat
    security_group_ids = [
      each.value.public_nat ? yandex_vpc_security_group.public.id : yandex_vpc_security_group.private.id
    ]
  }

  metadata = var.ssh_public_key != null ? {
    "ssh-keys" = "${var.vm_ssh_user}:${var.ssh_public_key}"
  } : {}

  labels = {
    project    = var.environment_prefix
    contour    = each.key
    role       = each.value.role
    managed_by = "terraform"
  }
}
