output "ssh_user" {
  description = "Default SSH user for Ubuntu instances"
  value       = "ubuntu"
}

output "monitoring_public_ip" {
  description = "Public IP of monitoring host used as SSH jump host"
  value = one([
    for _, instance in aws_instance.infra :
    instance.public_ip
    if instance.tags.Role == "monitoring"
  ])
}

output "python_app_public_ip" {
  description = "Public IP of python-app host"
  value = one([
    for _, instance in aws_instance.infra :
    instance.public_ip
    if instance.tags.Role == "python-app"
  ])
}


output "instance_private_ips_by_role" {
  description = "Private IPs of instances grouped by role"
  value = {
    python-app = {
      for name, instance in aws_instance.infra :
      name => instance.private_ip
      if instance.tags.Role == "python-app"
    }
    node2 = {
      for name, instance in aws_instance.infra :
      name => instance.private_ip
      if instance.tags.Role == "node2"
    }
    monitoring = {
      for name, instance in aws_instance.infra :
      name => instance.private_ip
      if instance.tags.Role == "monitoring"
    }
  }
}

output "instance_ids_by_role" {
  description = "Instance IDs grouped by role"
  value = {
    python-app = {
      for name, instance in aws_instance.infra :
      name => instance.id
      if instance.tags.Role == "python-app"
    }
    node2 = {
      for name, instance in aws_instance.infra :
      name => instance.id
      if instance.tags.Role == "node2"
    }
    monitoring = {
      for name, instance in aws_instance.infra :
      name => instance.id
      if instance.tags.Role == "monitoring"
    }
  }
}

output "instances_meta" {
  description = "Per-instance metadata derived from EC2 tags (used by inventory generation)"
  value = {
    for name, instance in aws_instance.infra :
    name => {
      role = try(instance.tags.Role, "")
    }
  }
}
