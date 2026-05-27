provider "aws" {
  region = var.aws_region
}

locals {
  resource_prefix   = "${var.name_prefix}-${var.environment}"
  frontend_base_url = "https://${module.frontend_static_site.cloudfront_domain_name}"
  orders_jar_path   = abspath("${path.root}/${var.orders_lambda_artifact_path}")
  admin_jar_path    = abspath("${path.root}/${var.admin_lambda_artifact_path}")
}

module "networking" {
  source      = "./modules/networking"
  name_prefix = local.resource_prefix
}

module "frontend_static_site" {
  source      = "./modules/frontend-static-site"
  name_prefix = local.resource_prefix
}

module "keycloak_ecs" {
  source                  = "./modules/keycloak-ecs"
  name_prefix             = local.resource_prefix
  public_subnet_ids       = module.networking.public_subnet_ids
  private_app_subnet_ids  = module.networking.private_app_subnet_ids
  private_db_subnet_ids   = module.networking.private_db_subnet_ids
  vpc_id                  = module.networking.vpc_id
  alb_security_group_id   = module.networking.alb_security_group_id
  ecs_security_group_id   = module.networking.ecs_security_group_id
  rds_security_group_id   = module.networking.rds_security_group_id
  frontend_base_url       = local.frontend_base_url
  api_audience            = var.api_audience
  keycloak_image_uri      = var.keycloak_image_uri
  keycloak_admin_username = var.keycloak_admin_username
  keycloak_admin_password = var.keycloak_admin_password
  db_username             = var.keycloak_db_username
  db_password             = var.keycloak_db_password
  db_engine_version       = var.keycloak_db_engine_version
}

module "orders_lambda" {
  source          = "./modules/java-lambda"
  name_prefix     = "${local.resource_prefix}-orders"
  artifact_path   = local.orders_jar_path
  handler         = "com.relogiosoft.awsdemo.orders.OrdersLambdaHandler::handleRequest"
  function_name   = "${local.resource_prefix}-orders"
  memory_size     = var.lambda_memory_mb
  timeout_seconds = var.lambda_timeout_seconds
}

module "admin_lambda" {
  source          = "./modules/java-lambda"
  name_prefix     = "${local.resource_prefix}-admin"
  artifact_path   = local.admin_jar_path
  handler         = "com.relogiosoft.awsdemo.admin.AdminLambdaHandler::handleRequest"
  function_name   = "${local.resource_prefix}-admin"
  memory_size     = var.lambda_memory_mb
  timeout_seconds = var.lambda_timeout_seconds
}

module "api_http" {
  count                    = var.deploy_api_http ? 1 : 0
  source                   = "./modules/api-http"
  name_prefix              = local.resource_prefix
  allowed_origin           = local.frontend_base_url
  jwt_issuer               = "${module.keycloak_ecs.public_url}/realms/demo"
  jwt_audience             = var.api_audience
  orders_lambda_invoke_arn = module.orders_lambda.invoke_arn
  orders_lambda_name       = module.orders_lambda.function_name
  admin_lambda_invoke_arn  = module.admin_lambda.invoke_arn
  admin_lambda_name        = module.admin_lambda.function_name
}

module "observability" {
  count                   = var.deploy_api_http ? 1 : 0
  source                  = "./modules/observability"
  name_prefix             = local.resource_prefix
  orders_lambda_name      = module.orders_lambda.function_name
  admin_lambda_name       = module.admin_lambda.function_name
  api_id                  = module.api_http[0].api_id
  api_stage_name          = module.api_http[0].stage_name
  ecs_cluster_name        = module.keycloak_ecs.ecs_cluster_name
  ecs_service_name        = module.keycloak_ecs.ecs_service_name
  rds_instance_identifier = module.keycloak_ecs.rds_instance_identifier
}
