variable "name_prefix" {
  description = "Prefix applied to the security group name. Result: '<name_prefix>-sg'."
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC to create the security group in."
  type        = string
}

variable "description" {
  description = "Description of the security group's purpose."
  type        = string
  default     = "Managed by Terraform"
}

variable "ingress_rules" {
  description = <<-EOT
    List of ingress rules. Each rule needs description, from_port, to_port, protocol.
    Provide either cidr_ipv4/cidr_ipv6 OR source_security_group_id (not both).

    Example:
      { description = "HTTPS", from_port = 443, to_port = 443, protocol = "tcp", cidr_ipv4 = "0.0.0.0/0" }
      { description = "App", from_port = 8080, to_port = 8080, protocol = "tcp", source_security_group_id = aws_security_group.alb.id }
  EOT
  type = list(object({
    description             = string
    from_port               = number
    to_port                 = number
    protocol                = string
    cidr_ipv4               = optional(string, null)
    cidr_ipv6               = optional(string, null)
    source_security_group_id = optional(string, null)
  }))
  default = []
}

variable "egress_rules" {
  description = "List of egress rules. Defaults to allow-all outbound if not specified."
  type = list(object({
    description = string
    protocol    = string
    from_port   = optional(number, null)
    to_port     = optional(number, null)
    cidr_ipv4   = optional(string, null)
    cidr_ipv6   = optional(string, null)
  }))
  default = [
    {
      description = "Allow all outbound"
      protocol    = "-1"
      cidr_ipv4   = "0.0.0.0/0"
    }
  ]
}

variable "tags" {
  description = "Map of tags applied to all resources."
  type        = map(string)
  default     = {}
}
