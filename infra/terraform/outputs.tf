output "frontend_bucket_name" {
  value       = module.frontend_static_site.bucket_name
  description = "S3 bucket name that stores the built SPA assets."
}

output "frontend_cloudfront_domain" {
  value       = module.frontend_static_site.cloudfront_domain_name
  description = "CloudFront domain name for the frontend SPA."
}

output "frontend_cloudfront_distribution_id" {
  value       = module.frontend_static_site.distribution_id
  description = "CloudFront distribution id for cache invalidations."
}

output "api_invoke_url" {
  value       = var.deploy_api_http ? module.api_http[0].api_endpoint : null
  description = "Base invoke URL for the API Gateway HTTP API."
}

output "api_id" {
  value       = var.deploy_api_http ? module.api_http[0].api_id : null
  description = "HTTP API identifier."
}

output "keycloak_public_url" {
  value       = module.keycloak_ecs.public_url
  description = "Public HTTPS URL for Keycloak through CloudFront."
}

output "keycloak_ecr_repository_url" {
  value       = module.keycloak_ecs.ecr_repository_url
  description = "ECR repository URL for the custom Keycloak image."
}

output "keycloak_ecs_cluster_name" {
  value       = module.keycloak_ecs.ecs_cluster_name
  description = "ECS cluster name that runs Keycloak."
}

output "keycloak_ecs_service_name" {
  value       = module.keycloak_ecs.ecs_service_name
  description = "ECS service name that runs Keycloak."
}

output "orders_lambda_name" {
  value       = module.orders_lambda.function_name
  description = "Orders business Lambda function name."
}

output "admin_lambda_name" {
  value       = module.admin_lambda.function_name
  description = "Admin business Lambda function name."
}

output "oidc_issuer" {
  value       = "${module.keycloak_ecs.public_url}/realms/demo"
  description = "OIDC issuer URL that the frontend and API Gateway JWT authorizer use."
}
