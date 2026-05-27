package com.relogiosoft.awsdemo.common.auth;

import org.junit.jupiter.api.Test;

import java.util.Set;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

class AuthorizationUtilsTest {

  private static final AuthenticatedUserContext USER = new AuthenticatedUserContext(
      "user-1",
      "user1",
      "tenantA",
      Set.of("user", "admin"),
      Set.of("orders:read", "orders:write"),
      "https://issuer.example.com/realms/demo",
      "api"
  );

  @Test
  void detectsRoleMembership() {
    assertTrue(AuthorizationUtils.hasRole(USER, "admin"));
    assertFalse(AuthorizationUtils.hasRole(USER, "finance"));
  }

  @Test
  void detectsScopeMembership() {
    assertTrue(AuthorizationUtils.hasScope(USER, "orders:read"));
    assertFalse(AuthorizationUtils.hasScope(USER, "orders:delete"));
  }

  @Test
  void matchesTenantByPathValue() {
    assertTrue(AuthorizationUtils.tenantMatches(USER, "tenantA"));
    assertFalse(AuthorizationUtils.tenantMatches(USER, "tenantB"));
  }
}
