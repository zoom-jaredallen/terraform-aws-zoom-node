locals {
  deployment_ami_catalog = jsondecode(file("${path.module}/../aws-ami-catalog.json"))

  catalog_prod_ami_id = try(trimspace(local.deployment_ami_catalog.prod[var.aws_region]), "")
  catalog_dev_ami_id  = try(trimspace(local.deployment_ami_catalog.dev[var.aws_region]), "")

  effective_prod_ami_id = var.prod_ami_id != null && trimspace(var.prod_ami_id) != "" ? trimspace(var.prod_ami_id) : local.catalog_prod_ami_id
  effective_dev_ami_id  = var.dev_ami_id != null && trimspace(var.dev_ami_id) != "" ? trimspace(var.dev_ami_id) : local.catalog_dev_ami_id

  nodes = {
    meetings_hybrid-01 = {
      node_name         = "us-east1-zmh-node1"
      fqdn              = "us-east1-zmh-node1.zoomdemos.com"
      role              = "meetings_hybrid"
      instance_type     = var.meetings_hybrid_instance_type
      image_channel     = "prod"
      image_id          = null
      root_volume_gb    = 200
      private_ips       = ["10.40.0.10", "10.40.0.11", "10.40.0.12", "10.40.0.13", "10.40.0.14"]
      elastic_ips       = 5
      subnet_tier       = "public"
      source_dest_check = true
      security_profile  = "meetings_hybrid"
      iam_profile_key   = "meetings_hybrid"
    }
    meetings_hybrid-02 = {
      node_name         = "us-east1-zmh-node2"
      fqdn              = "us-east1-zmh-node2.zoomdemos.com"
      role              = "meetings_hybrid"
      instance_type     = var.meetings_hybrid_instance_type
      image_channel     = "prod"
      image_id          = null
      root_volume_gb    = 200
      private_ips       = ["10.40.0.50", "10.40.0.51", "10.40.0.52", "10.40.0.53", "10.40.0.54"]
      elastic_ips       = 5
      subnet_tier       = "public"
      source_dest_check = true
      security_profile  = "meetings_hybrid"
      iam_profile_key   = "meetings_hybrid"
    }
    kubernetes_master-01 = {
      node_name         = "us-east1-cluster-master1"
      fqdn              = "us-east1-cluster-master1.zoomdemos.com"
      role              = "kubernetes_master"
      instance_type     = var.kubernetes_master_instance_type
      image_channel     = "dev"
      image_id          = null
      root_volume_gb    = 500
      private_ips       = ["10.40.0.20"]
      elastic_ips       = 1
      subnet_tier       = "public"
      source_dest_check = false
      security_profile  = "kubernetes_master"
      iam_profile_key   = "kubernetes"
    }
    kubernetes_master-02 = {
      node_name         = "us-east1-cluster-master2"
      fqdn              = "us-east1-cluster-master2.zoomdemos.com"
      role              = "kubernetes_master"
      instance_type     = var.kubernetes_master_instance_type
      image_channel     = "dev"
      image_id          = null
      root_volume_gb    = 500
      private_ips       = ["10.40.0.30"]
      elastic_ips       = 1
      subnet_tier       = "public"
      source_dest_check = false
      security_profile  = "kubernetes_master"
      iam_profile_key   = "kubernetes"
    }
    kubernetes_master-03 = {
      node_name         = "us-east1-cluster-master3"
      fqdn              = "us-east1-cluster-master3.zoomdemos.com"
      role              = "kubernetes_master"
      instance_type     = var.kubernetes_master_instance_type
      image_channel     = "dev"
      image_id          = null
      root_volume_gb    = 500
      private_ips       = ["10.40.0.40"]
      elastic_ips       = 1
      subnet_tier       = "public"
      source_dest_check = false
      security_profile  = "kubernetes_master"
      iam_profile_key   = "kubernetes"
    }
    kubernetes_workers-01 = {
      node_name         = "us-east1-cluster-worker1"
      fqdn              = "us-east1-cluster-worker1.zoomdemos.com"
      role              = "kubernetes_worker"
      instance_type     = var.kubernetes_worker_instance_type
      image_channel     = "prod"
      image_id          = null
      root_volume_gb    = 200
      private_ips       = ["10.40.1.60"]
      elastic_ips       = 0
      subnet_tier       = "private"
      source_dest_check = true
      security_profile  = "kubernetes_worker"
      iam_profile_key   = "kubernetes"
    }
    kubernetes_workers-02 = {
      node_name         = "us-east1-cluster-worker2"
      fqdn              = "us-east1-cluster-worker2.zoomdemos.com"
      role              = "kubernetes_worker"
      instance_type     = var.kubernetes_worker_instance_type
      image_channel     = "prod"
      image_id          = null
      root_volume_gb    = 200
      private_ips       = ["10.40.1.70"]
      elastic_ips       = 0
      subnet_tier       = "private"
      source_dest_check = true
      security_profile  = "kubernetes_worker"
      iam_profile_key   = "kubernetes"
    }
    kubernetes_workers-03 = {
      node_name         = "us-east1-cluster-worker3"
      fqdn              = "us-east1-cluster-worker3.zoomdemos.com"
      role              = "kubernetes_worker"
      instance_type     = var.kubernetes_worker_instance_type
      image_channel     = "prod"
      image_id          = null
      root_volume_gb    = 200
      private_ips       = ["10.40.1.80"]
      elastic_ips       = 0
      subnet_tier       = "private"
      source_dest_check = true
      security_profile  = "kubernetes_worker"
      iam_profile_key   = "kubernetes"
    }
    ai_services-01 = {
      node_name         = "us-east1-cluster-gpuworker1"
      fqdn              = "us-east1-cluster-gpuworker1.zoomdemos.com"
      role              = "ai_services"
      instance_type     = var.ai_services_instance_type
      image_channel     = "prod"
      image_id          = var.ai_services_ami_id
      root_volume_gb    = 500
      private_ips       = ["10.40.1.110"]
      elastic_ips       = 0
      subnet_tier       = "private"
      source_dest_check = true
      security_profile  = "kubernetes_worker"
      iam_profile_key   = "kubernetes"
    }
  }
}
