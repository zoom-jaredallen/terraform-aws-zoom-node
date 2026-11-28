variable "aws_region" {
  description = "AWS Region in which to deploy Zoom Node resources."
  type        = string
}

variable "aws_max_retries" {
  description = "Maximum AWS provider API retries."
  type        = number
  default     = 5
}

variable "aws_retry_mode" {
  description = "AWS provider retry mode."
  type        = string
  default     = "standard"
}

variable "availability_zones" {
  description = "Ordered Availability Zones used by the deployment."
  type        = list(string)
}

variable "environment_name" {
  description = "Short environment identifier used in resource names."
  type        = string
}

variable "domain_name" {
  description = "DNS suffix appended to generated Zoom Node hostnames."
  type        = string
}

variable "vpc_cidr" {
  description = "IPv4 CIDR for the module-managed VPC."
  type        = string
}

variable "management_cidrs" {
  description = "Trusted IPv4 CIDRs allowed to administer Zoom Nodes."
  type        = list(string)
}

variable "registration_code" {
  description = "Fresh Zoom Node registration code used by newly created nodes."
  type        = string
  sensitive   = true
}

variable "prod_ami_id" {
  description = "Customer-accessible production Zoom Node AMI in aws_region."
  type        = string
}

variable "meetings_hybrid_capacity" {
  description = "Concurrent private meeting attendees supported by Meetings Hybrid."
  type        = number
  default     = 500
}

variable "tags" {
  description = "Common tags applied to module-managed AWS resources."
  type        = map(string)
  default     = {}
}
