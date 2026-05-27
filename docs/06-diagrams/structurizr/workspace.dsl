workspace "Keycloak Identity Authorization Demo" "AWS showcase for OAuth 2.0 + OIDC identity-aware frontend and API delivery" {

  model {
    user = person "Browser User" "Authenticates via Keycloak and calls protected API endpoints."
    operator = person "Operator / Engineer" "Deploys, monitors, and operates the environment."

    github = softwareSystem "GitHub Actions" "CI/CD — runs tests, Terraform plan, and deploy workflows using OIDC credentials." {
      tags "External"
    }

    demo = softwareSystem "Keycloak Identity Authorization Demo" "OAuth 2.0 + OIDC protected full-stack application on AWS." {

      cdn = container "CloudFront" "Serves the static SPA assets globally. Entry point for browser traffic." "Amazon CloudFront"

      frontend = container "Frontend SPA" "React single-page application. Implements OIDC Authorization Code + PKCE login, logout, and silent token refresh." "React 18 + Vite" {
        tags "Browser"
      }

      keycloak = container "Keycloak" "OAuth 2.0 authorization server and OpenID Connect provider. Issues access tokens, ID tokens, and refresh tokens. Hosts the login UI." "Keycloak 24 on ECS Fargate"

      apiGateway = container "API Gateway" "HTTP API entry point. Validates JWT issuer, audience, and signature via JWKS before forwarding to Lambda." "Amazon API Gateway HTTP API"

      ordersLambda = container "Orders Lambda" "Handles GET /orders, POST /orders, and GET /tenants/{id}/orders. Enforces orders:read, orders:write scopes and tenant_id claim (ABAC)." "Java 21 AWS Lambda"

      adminLambda = container "Admin Lambda" "Handles GET /admin/health. Enforces admin role." "Java 21 AWS Lambda"

      db = container "PostgreSQL" "Keycloak realm, user, session, and credential persistence." "Amazon RDS PostgreSQL 16"
    }

    # User flows
    user -> cdn "Opens frontend URL"
    cdn -> frontend "Serves SPA assets"
    frontend -> keycloak "Authorization Code + PKCE — login, token exchange, refresh, logout"
    frontend -> apiGateway "API calls with bearer token (Authorization header)"

    # API flows
    apiGateway -> ordersLambda "Invokes with validated JWT claims context"
    apiGateway -> adminLambda "Invokes with validated JWT claims context"

    # Persistence
    keycloak -> db "Persists realm, sessions, and users"

    # Delivery
    operator -> github "Triggers deploy and destroy workflows"
    github -> demo "Deploys via Terraform + GitHub Actions OIDC"
  }

  views {
    systemContext demo "SystemContext" "System in context — browser users, operator, and external CI/CD system." {
      include *
      autoLayout lr
    }

    container demo "Containers" "Internal containers — frontend, identity provider, API edge, business Lambdas, and persistence." {
      include *
      autoLayout lr
    }

    theme default
  }
}
