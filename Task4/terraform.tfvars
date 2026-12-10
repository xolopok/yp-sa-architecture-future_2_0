default_zone       = "ru-central1-a"
environment_prefix = "future20"

ssh_allowed_cidrs = ["0.0.0.0/0"]

vm_image_family  = "ubuntu-2204-lts"
vm_platform_id   = "standard-v3"
vm_cores         = 2
vm_core_fraction = 20
vm_memory_gb     = 4
vm_preemptible   = true

boot_disk_type    = "network-hdd"
boot_disk_size_gb = 15

data_disk_type    = "network-ssd"
data_disk_size_gb = 10

nodes = {
  edge = {
    zone       = "ru-central1-a"
    cidr       = "10.10.1.0/24"
    public_nat = true
    role       = "edge-b2b-iam"
  }
  domains = {
    zone       = "ru-central1-e"
    cidr       = "10.10.2.0/24"
    public_nat = false
    role       = "business-domains"
  }
  data = {
    zone       = "ru-central1-d"
    cidr       = "10.10.3.0/24"
    public_nat = false
    role       = "data-platform"
  }
}
