########################################
# MSK (Managed Streaming for Kafka) Module
########################################
#
# Approximate monthly costs (us-east-1):
#   kafka.t3.small (3 brokers):    ~$153/month
#   kafka.m5.large (3 brokers):    ~$540/month
#   kafka.m5.4xlarge (3 brokers):  ~$2,160/month
#   EBS storage (per broker):      $0.10/GB/month
#
#   Typical cost:
#     Dev (3x t3.small, 20GB/broker):    ~$159/month
#     Prod (3x m5.large, 100GB/broker):  ~$570/month
#

locals {
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "msk"
  })

  cluster_name = "${var.name_prefix}-kafka"
}

########################################
# MSK Configuration
########################################

resource "aws_msk_configuration" "this" {
  name           = "${local.cluster_name}-config"
  kafka_versions = [var.kafka_version]

  server_properties = var.server_properties
}

########################################
# MSK Cluster
########################################

resource "aws_msk_cluster" "this" {
  cluster_name           = local.cluster_name
  kafka_version          = var.kafka_version
  number_of_broker_nodes = var.number_of_broker_nodes

  broker_node_group_info {
    instance_type   = var.instance_type
    client_subnets  = var.subnet_ids
    security_groups = var.security_group_ids

    storage_info {
      ebs_storage_info {
        volume_size = var.ebs_volume_size
      }
    }
  }

  client_authentication {
    sasl {
      iam   = var.enable_iam_auth
      scram = false
    }
    tls {
      enabled = var.enable_tls_auth
    }
  }

  encryption_info {
    encryption_at_rest_kms_key_arn = var.kms_key_arn

    encryption_in_transit {
      client_broker = "TLS"
      in_cluster    = true
    }
  }

  open_monitoring {
    prometheus {
      jmx_exporter {
        enabled_in_broker = true
      }
      node_exporter {
        enabled_in_broker = true
      }
    }
  }

  logging_info {
    broker_logs {
      cloudwatch_logs {
        enabled   = var.log_group_name != null
        log_group = var.log_group_name
      }
    }
  }

  configuration_info {
    arn      = aws_msk_configuration.this.arn
    revision = aws_msk_configuration.this.latest_revision
  }

  tags = merge(local.common_tags, {
    Name = local.cluster_name
  })
}
