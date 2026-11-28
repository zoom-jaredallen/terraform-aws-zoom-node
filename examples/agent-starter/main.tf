module "zoom_node" {
  source = "../.."

  environment_name       = var.environment_name
  domain_name            = var.domain_name
  deployment_mode        = "public_cloud"
  network_mode           = "create_new"
  registration_code      = var.registration_code
  generate_node_password = true

  image_ids = {
    prod = { (var.aws_region) = var.prod_ami_id }
  }

  source_cidrs = {
    zoom_clients        = ["0.0.0.0/0"]
    zoom_cloud          = ["0.0.0.0/0"]
    remote_management_1 = var.management_cidrs
    internal_traffic    = [var.vpc_cidr]
  }

  workloads = {
    meetings_hybrid = {
      enabled  = true
      capacity = var.meetings_hybrid_capacity
    }
  }

  aws = {
    vpc_cidr           = var.vpc_cidr
    availability_zones = var.availability_zones
  }

  tags = var.tags
}
