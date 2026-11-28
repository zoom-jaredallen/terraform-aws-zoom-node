module "zoom_node" {
  source = "../.."

  environment_name         = "use1lab"
  domain_name              = "zoomdemos.com"
  deployment_mode          = "public_cloud"
  network_mode             = "create_new"
  availability_zone_config = "single_az"
  registration_code        = var.registration_code
  generate_node_password   = true

  image_ids = {
    prod = local.effective_prod_ami_id != "" ? { (var.aws_region) = local.effective_prod_ami_id } : {}
    dev  = local.effective_dev_ami_id != "" ? { (var.aws_region) = local.effective_dev_ami_id } : {}
  }

  source_cidrs = {
    zoom_clients        = ["0.0.0.0/0"]
    remote_management_1 = var.management_cidrs
    internal_traffic    = ["10.40.0.0/16"]
  }

  workloads = {
    hybrid_recording = {
      enabled                      = true
      capacity                     = 30
      instance_type                = "m6i.8xlarge"
      node_private_ip_start_offset = 110
    }
  }

  control_plane_virtual_ip = {
    address         = "10.40.0.250"
    assignment_mode = "node"
    owner_node_key  = "kubernetes_master-01"
  }

  explicit_nodes = {
    for node_key, node in local.nodes : node_key => {
      node_name                            = node.node_name
      fqdn                                 = node.fqdn
      role                                 = node.role
      instance_type                        = node.instance_type
      image_channel                        = node.image_channel
      image_id                             = node.image_id
      root_volume_gb                       = node.root_volume_gb
      private_ips                          = node.private_ips
      elastic_ips_per_node                 = node.elastic_ips
      subnet_tier                          = node.subnet_tier
      subnet_index                         = 0
      purchase_option                      = "on_demand"
      source_dest_check                    = node.source_dest_check
      metadata_http_put_response_hop_limit = 3
      security_profile                     = node.security_profile
      iam_profile_key                      = node.iam_profile_key
    }
  }

  aws = {
    vpc_cidr             = "10.40.0.0/16"
    public_subnet_cidrs  = ["10.40.0.0/24"]
    private_subnet_cidrs = ["10.40.1.0/24"]
    availability_zones   = [var.availability_zone]
    create_nat_gateway   = true
    network_interface_names_by_instance_type = {
      "g6.12xlarge" = "enp39s0"
      "m6i.8xlarge" = "ens5"
    }
    instance_tags = {
      PatchGroup  = "Linux"
      appliance   = "true"
      cost_center = "solution_engineering"
    }
    s3_bucket_access = {
      hybrid_recording = {
        bucket_name      = var.s3_bucket_name
        mode             = "use_existing"
        iam_profile_keys = ["HybridRecording"]
        actions          = ["s3:*"]
      }
      kubernetes = {
        bucket_name      = var.s3_bucket_name
        mode             = "create_new"
        iam_profile_keys = ["kubernetes"]
        actions          = ["s3:*"]
      }
    }
  }

  tags = {
    Environment = "Lab"
  }
}
