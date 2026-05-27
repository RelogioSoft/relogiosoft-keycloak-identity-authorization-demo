package com.relogiosoft.awsdemo.common.auth;

public final class AuthorizationUtils {

  private AuthorizationUtils() {
  }

  public static boolean hasRole(AuthenticatedUserContext user, String role) {
    return user != null && role != null && user.roles() != null && user.roles().contains(role);
  }

  public static boolean hasScope(AuthenticatedUserContext user, String scope) {
    return user != null && scope != null && user.scopes() != null && user.scopes().contains(scope);
  }

  public static boolean tenantMatches(AuthenticatedUserContext user, String tenantId) {
    return user != null && tenantId != null && tenantId.equals(user.tenantId());
  }
}
