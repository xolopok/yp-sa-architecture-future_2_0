variable "cloud_id" {
  description = "Yandex Cloud ID; falls back to YC_CLOUD_ID environment variable when null."
  type        = string
  default     = null
}

variable "folder_id" {
  description = "Yandex Cloud Folder ID; falls back to YC_FOLDER_ID environment variable when null."
  type        = string
  default     = null
}

variable "default_zone" {
  description = "Default Yandex Cloud availability zone for regional provider operations."
  type        = string
  default     = "ru-central1-a"

  validation {
    condition     = contains(["ru-central1-a", "ru-central1-d", "ru-central1-e"], var.default_zone)
    error_message = "default_zone must be one of ru-central1-a, ru-central1-d, or ru-central1-e."
  }
}

variable "environment_prefix" {
  description = "Naming prefix applied to all Yandex Cloud IaaS resources."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,20}$", var.environment_prefix))
    error_message = "environment_prefix must start with a lowercase letter and contain only lowercase letters, digits, and hyphens."
  }
}

variable "ssh_allowed_cidrs" {
  description = "IPv4 CIDR blocks permitted to reach TCP port 22 on public ingress VMs."
  type        = list(string)
}

variable "vm_image_family" {
  description = "Public Compute Cloud OS image family for VM boot disks."
  type        = string
}

variable "vm_platform_id" {
  description = "Yandex Compute Cloud hardware platform ID."
  type        = string
}

variable "vm_cores" {
  description = "Number of vCPUs allocated to each VM."
  type        = number

  validation {
    condition     = contains([2, 4, 6, 8, 10, 12, 14, 16], var.vm_cores)
    error_message = "vm_cores must be an even vCPU count supported by Yandex Compute Cloud."
  }
}

variable "vm_core_fraction" {
  description = "Guaranteed vCPU performance level percentage (20, 50, or 100 on standard-v3)."
  type        = number

  validation {
    condition     = contains([20, 50, 100], var.vm_core_fraction)
    error_message = "vm_core_fraction must be 20, 50, or 100 for standard-v3."
  }
}

variable "vm_memory_gb" {
  description = "RAM size in GB allocated to each VM."
  type        = number

  validation {
    condition     = var.vm_memory_gb >= 1 && var.vm_memory_gb <= 64
    error_message = "vm_memory_gb must be between 1 and 64 GB."
  }
}

variable "vm_preemptible" {
  description = "Whether VMs run in preemptible scheduling mode to reduce cost in non-production environments."
  type        = bool
}

variable "boot_disk_type" {
  description = "Disk type for OS boot volumes (network-hdd or network-ssd)."
  type        = string

  validation {
    condition     = contains(["network-hdd", "network-ssd"], var.boot_disk_type)
    error_message = "boot_disk_type must be network-hdd or network-ssd."
  }
}

variable "boot_disk_size_gb" {
  description = "OS boot disk size in GB."
  type        = number

  validation {
    condition     = var.boot_disk_size_gb >= 10 && var.boot_disk_size_gb <= 256
    error_message = "boot_disk_size_gb must be between 10 and 256 GB."
  }
}

variable "data_disk_type" {
  description = "Disk type for persistent attached data volumes."
  type        = string

  validation {
    condition     = contains(["network-hdd", "network-ssd"], var.data_disk_type)
    error_message = "data_disk_type must be network-hdd or network-ssd."
  }
}

variable "data_disk_size_gb" {
  description = "Persistent data disk size in GB."
  type        = number

  validation {
    condition     = var.data_disk_size_gb >= 10 && var.data_disk_size_gb <= 1024
    error_message = "data_disk_size_gb must be between 10 and 1024 GB."
  }
}

variable "vm_ssh_user" {
  description = "Linux username configured via cloud metadata when ssh_public_key is set."
  type        = string
  default     = "ubuntu"
}

variable "ssh_public_key" {
  description = "Optional SSH public key string injected into VM metadata; null skips SSH metadata injection."
  type        = string
  default     = null
}

variable "nodes" {
  description = "Topology map of deployment contours, availability zones, subnet CIDRs, and public NAT settings."
  type = map(object({
    zone       = string
    cidr       = string
    public_nat = bool
    role       = string
  }))

  validation {
    condition = alltrue([
      for node in values(var.nodes) :
      contains(["ru-central1-a", "ru-central1-d", "ru-central1-e"], node.zone) && can(cidrhost(node.cidr, 0))
    ])
    error_message = "Every node must specify a valid CIDR block and a zone in ru-central1-a, ru-central1-d, or ru-central1-e."
  }
}
