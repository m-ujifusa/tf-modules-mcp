output "efs_id" {
  description = "ID of the EFS file system. Use in mount commands and aws_efs_mount_target references."
  value       = aws_efs_file_system.this.id
}

output "efs_arn" {
  description = "ARN of the EFS file system. Use in IAM policies."
  value       = aws_efs_file_system.this.arn
}

output "dns_name" {
  description = "DNS name of the EFS file system. Format: '<fs-id>.efs.<region>.amazonaws.com'. Use as the NFS mount source."
  value       = aws_efs_file_system.this.dns_name
}

output "mount_target_ids" {
  description = "Map of subnet index to mount target ID."
  value       = { for idx, mt in aws_efs_mount_target.this : idx => mt.id }
}

output "access_point_ids" {
  description = "Map of access point name to access point ID. Use in ECS task definitions and EKS PersistentVolumes."
  value       = { for name, ap in aws_efs_access_point.this : name => ap.id }
}
