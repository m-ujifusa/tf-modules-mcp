########################################
# DynamoDB Table -- Example Configurations
########################################
#
# | Configuration                             | Cost/mo  | Use case                  |
# |-------------------------------------------|----------|---------------------------|
# | On-demand, 1M W + 5M R/mo, 10GB          | ~$4      | Low/variable traffic      |
# | Provisioned 10R/10W, autoscaling, 100GB   | ~$32     | Predictable traffic       |
# | On-demand with streams                    | ~$6      | Event-driven processing   |
#

########################################
# Simple Session Table -- On-demand
########################################

module "sessions" {
  source = "../"

  name_prefix = "myapp-prod"
  table_name  = "sessions"

  billing_mode = "PAY_PER_REQUEST"

  hash_key  = "userId"
  range_key = "sessionId"

  attributes = [
    { name = "userId",    type = "S" },
    { name = "sessionId", type = "S" },
  ]

  ttl_attribute = "expiresAt"  # Sessions auto-expire
  enable_pitr   = true
  deletion_protection = true

  tags = { Environment = "production" }
}

########################################
# Events Table -- With GSI and Streams
########################################

module "events" {
  source = "../"

  name_prefix = "myapp-prod"
  table_name  = "events"

  billing_mode = "PAY_PER_REQUEST"

  hash_key  = "aggregateId"
  range_key = "timestamp"

  attributes = [
    { name = "aggregateId", type = "S" },
    { name = "timestamp",   type = "N" },
    { name = "eventType",   type = "S" },
  ]

  global_secondary_indexes = [
    {
      name      = "EventTypeIndex"
      hash_key  = "eventType"
      range_key = "timestamp"
    }
  ]

  stream_view_type = "NEW_AND_OLD_IMAGES"  # Feed Lambda for projections

  enable_pitr         = true
  deletion_protection = true

  tags = { Environment = "production" }
}

########################################
# High-throughput -- Provisioned with autoscaling
########################################

module "products" {
  source = "../"

  name_prefix = "myapp-prod"
  table_name  = "products"

  billing_mode   = "PROVISIONED"
  read_capacity  = 100
  write_capacity = 25

  enable_autoscaling    = true
  autoscaling_read_max  = 1000
  autoscaling_write_max = 250

  hash_key = "productId"

  attributes = [
    { name = "productId",  type = "S" },
    { name = "categoryId", type = "S" },
  ]

  global_secondary_indexes = [
    {
      name      = "CategoryIndex"
      hash_key  = "categoryId"
    }
  ]

  enable_pitr = true

  tags = { Environment = "production" }
}
