output "vpc_id" {
  description = "ID of the Yandex Cloud VPC network."
  value       = yandex_vpc_network.main.id
}

output "nat_gateway_id" {
  description = "ID of the shared egress VPC NAT gateway for private subnets."
  value       = yandex_vpc_gateway.egress_nat.id
}

output "route_table_id" {
  description = "ID of the private egress VPC route table."
  value       = yandex_vpc_route_table.private_egress.id
}

output "security_group_ids" {
  description = "IDs of the public and private VPC security groups."
  value = {
    public  = yandex_vpc_security_group.public.id
    private = yandex_vpc_security_group.private.id
  }
}

output "subnet_ids" {
  description = "Map of contour keys to created VPC subnet IDs and CIDRs."
  value = {
    for key, subnet in yandex_vpc_subnet.subnets : key => {
      id   = subnet.id
      zone = subnet.zone
      cidr = tolist(subnet.v4_cidr_blocks)[0]
    }
  }
}

output "data_disk_ids" {
  description = "Map of contour keys to persistent SSD Compute disk IDs."
  value = {
    for key, disk in yandex_compute_disk.data : key => disk.id
  }
}

output "vm_instances" {
  description = "Connection and placement details of provisioned Compute Cloud VMs."
  value = {
    for key, instance in yandex_compute_instance.vm : key => {
      id           = instance.id
      name         = instance.name
      fqdn         = instance.fqdn
      zone         = instance.zone
      private_ip   = instance.network_interface[0].ip_address
      public_ip    = instance.network_interface[0].nat_ip_address
      data_disk_id = yandex_compute_disk.data[key].id
    }
  }
}
