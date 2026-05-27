package com.relogiosoft.awsdemo.common.auth;

import com.amazonaws.services.lambda.runtime.events.APIGatewayV2HTTPEvent;
import org.junit.jupiter.api.Test;

import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

class AuthorizerContextExtractorTest {

  @Test
  void extractsFromJwtAuthorizerClaims() {
    APIGatewayV2HTTPEvent event = new APIGatewayV2HTTPEvent();
    APIGatewayV2HTTPEvent.RequestContext context = new APIGatewayV2HTTPEvent.RequestContext();
    APIGatewayV2HTTPEvent.RequestContext.Authorizer authorizer = new APIGatewayV2HTTPEvent.RequestContext.Authorizer();
    APIGatewayV2HTTPEvent.RequestContext.Authorizer.JWT jwt =
        new APIGatewayV2HTTPEvent.RequestContext.Authorizer.JWT();

    jwt.setClaims(Map.of(
        "sub", "user-1",
        "preferred_username", "user1",
        "tenant_id", "tenantA",
        "realm_access.roles", "admin,user",
        "iss", "https://issuer.example.com/realms/demo",
        "aud", "api"
    ));
    jwt.setScopes(List.of("orders:read", "orders:write"));
    authorizer.setJwt(jwt);
    context.setAuthorizer(authorizer);
    event.setRequestContext(context);

    AuthenticatedUserContext user = AuthorizerContextExtractor.extract(event);
    assertNotNull(user);
    assertEquals("user-1", user.subject());
    assertEquals("user1", user.username());
    assertEquals("tenantA", user.tenantId());
    assertTrue(user.roles().contains("admin"));
    assertTrue(user.scopes().contains("orders:write"));
  }

  @Test
  void fallsBackToUsernameWhenJwtSubIsMissing() {
    APIGatewayV2HTTPEvent event = new APIGatewayV2HTTPEvent();
    APIGatewayV2HTTPEvent.RequestContext context = new APIGatewayV2HTTPEvent.RequestContext();
    APIGatewayV2HTTPEvent.RequestContext.Authorizer authorizer = new APIGatewayV2HTTPEvent.RequestContext.Authorizer();
    APIGatewayV2HTTPEvent.RequestContext.Authorizer.JWT jwt =
        new APIGatewayV2HTTPEvent.RequestContext.Authorizer.JWT();

    jwt.setClaims(Map.of(
        "preferred_username", "tenantBUser",
        "tenant_id", "tenantB",
        "scope", "orders:read",
        "iss", "https://issuer.example.com/realms/demo",
        "aud", "api"
    ));
    authorizer.setJwt(jwt);
    context.setAuthorizer(authorizer);
    event.setRequestContext(context);

    AuthenticatedUserContext user = AuthorizerContextExtractor.extract(event);
    assertNotNull(user);
    assertEquals("tenantBUser", user.subject());
    assertEquals("tenantBUser", user.username());
    assertEquals("tenantB", user.tenantId());
    assertTrue(user.scopes().contains("orders:read"));
  }

  @Test
  void extractsScopesFromJwtAuthorizerClaimsOnly() {
    APIGatewayV2HTTPEvent event = new APIGatewayV2HTTPEvent();
    APIGatewayV2HTTPEvent.RequestContext context = new APIGatewayV2HTTPEvent.RequestContext();
    APIGatewayV2HTTPEvent.RequestContext.Authorizer authorizer = new APIGatewayV2HTTPEvent.RequestContext.Authorizer();
    APIGatewayV2HTTPEvent.RequestContext.Authorizer.JWT jwt =
        new APIGatewayV2HTTPEvent.RequestContext.Authorizer.JWT();

    jwt.setClaims(Map.of(
        "sub", "user-4",
        "preferred_username", "user1",
        "tenant_id", "tenantA",
        "realm_access.roles", "user",
        "azp", "spa-client",
        "aud", "api",
        "iss", "https://issuer.example.com/realms/demo"
    ));
    jwt.setScopes(List.of("openid", "orders:read"));
    authorizer.setJwt(jwt);
    context.setAuthorizer(authorizer);
    event.setRequestContext(context);

    AuthenticatedUserContext user = AuthorizerContextExtractor.extract(event);
    assertNotNull(user);
    assertEquals("user-4", user.subject());
    assertEquals("user1", user.username());
    assertEquals("tenantA", user.tenantId());
    assertTrue(user.roles().contains("user"));
    assertTrue(user.scopes().contains("orders:read"));
    assertEquals("api", user.audience());
  }

  @Test
  void extractsRealmRolesFromSerializedJwtClaim() {
    APIGatewayV2HTTPEvent event = new APIGatewayV2HTTPEvent();
    APIGatewayV2HTTPEvent.RequestContext context = new APIGatewayV2HTTPEvent.RequestContext();
    APIGatewayV2HTTPEvent.RequestContext.Authorizer authorizer = new APIGatewayV2HTTPEvent.RequestContext.Authorizer();
    APIGatewayV2HTTPEvent.RequestContext.Authorizer.JWT jwt =
        new APIGatewayV2HTTPEvent.RequestContext.Authorizer.JWT();

    jwt.setClaims(Map.of(
        "sub", "admin-1",
        "preferred_username", "admin1",
        "tenant_id", "tenantA",
        "realm_access", "{\"roles\":[\"admin\"]}",
        "aud", "api",
        "iss", "https://issuer.example.com/realms/demo"
    ));
    jwt.setScopes(List.of("openid", "orders:read", "orders:write"));
    authorizer.setJwt(jwt);
    context.setAuthorizer(authorizer);
    event.setRequestContext(context);

    AuthenticatedUserContext user = AuthorizerContextExtractor.extract(event);
    assertNotNull(user);
    assertEquals("admin-1", user.subject());
    assertEquals("admin1", user.username());
    assertEquals("tenantA", user.tenantId());
    assertTrue(user.roles().contains("admin"));
    assertTrue(user.scopes().contains("orders:write"));
  }

  @Test
  void extractsSpaceSeparatedScopeFromJwtClaimsWhenJwtScopesListIsMissing() {
    APIGatewayV2HTTPEvent event = new APIGatewayV2HTTPEvent();
    APIGatewayV2HTTPEvent.RequestContext context = new APIGatewayV2HTTPEvent.RequestContext();
    APIGatewayV2HTTPEvent.RequestContext.Authorizer authorizer = new APIGatewayV2HTTPEvent.RequestContext.Authorizer();
    APIGatewayV2HTTPEvent.RequestContext.Authorizer.JWT jwt =
        new APIGatewayV2HTTPEvent.RequestContext.Authorizer.JWT();

    jwt.setClaims(Map.of(
        "sub", "admin-3",
        "preferred_username", "admin1",
        "tenant_id", "tenantA",
        "realm_access", "{\"roles\":[\"admin\"]}",
        "scope", "openid orders:read orders:write",
        "aud", "api",
        "iss", "https://issuer.example.com/realms/demo"
    ));
    authorizer.setJwt(jwt);
    context.setAuthorizer(authorizer);
    event.setRequestContext(context);

    AuthenticatedUserContext user = AuthorizerContextExtractor.extract(event);
    assertNotNull(user);
    assertTrue(user.roles().contains("admin"));
    assertTrue(user.scopes().contains("orders:read"));
    assertTrue(user.scopes().contains("orders:write"));
  }

  @Test
  void extractsRealmRolesFromApiGatewayMapStyleClaim() {
    APIGatewayV2HTTPEvent event = new APIGatewayV2HTTPEvent();
    APIGatewayV2HTTPEvent.RequestContext context = new APIGatewayV2HTTPEvent.RequestContext();
    APIGatewayV2HTTPEvent.RequestContext.Authorizer authorizer = new APIGatewayV2HTTPEvent.RequestContext.Authorizer();
    APIGatewayV2HTTPEvent.RequestContext.Authorizer.JWT jwt =
        new APIGatewayV2HTTPEvent.RequestContext.Authorizer.JWT();

    jwt.setClaims(Map.of(
        "sub", "admin-2",
        "preferred_username", "admin2",
        "tenant_id", "tenantA",
        "realm_access", "map[roles:[admin support]]",
        "aud", "api",
        "iss", "https://issuer.example.com/realms/demo"
    ));
    jwt.setScopes(List.of("openid", "orders:read"));
    authorizer.setJwt(jwt);
    context.setAuthorizer(authorizer);
    event.setRequestContext(context);

    AuthenticatedUserContext user = AuthorizerContextExtractor.extract(event);
    assertNotNull(user);
    assertTrue(user.roles().contains("admin"));
    assertTrue(user.roles().contains("support"));
  }

  @Test
  void returnsNullWhenAuthorizerBlockIsMissing() {
    APIGatewayV2HTTPEvent event = new APIGatewayV2HTTPEvent();
    assertNull(AuthorizerContextExtractor.extract(event));
  }
}
