package com.relogiosoft.awsdemo.common.auth;

import com.amazonaws.services.lambda.runtime.events.APIGatewayV2HTTPEvent;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;

import java.util.Arrays;
import java.util.Collections;
import java.util.LinkedHashSet;
import java.util.Map;
import java.util.Set;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import java.util.stream.Collectors;

public final class AuthorizerContextExtractor {

  private static final ObjectMapper OBJECT_MAPPER = new ObjectMapper();
  private static final Pattern REALM_ACCESS_ROLES_PATTERN = Pattern.compile("roles:\\[([^\\]]*)\\]");

  private AuthorizerContextExtractor() {
  }

  public static AuthenticatedUserContext extract(APIGatewayV2HTTPEvent event) {
    APIGatewayV2HTTPEvent.RequestContext.Authorizer.JWT jwt = event != null
        && event.getRequestContext() != null
        && event.getRequestContext().getAuthorizer() != null
        && event.getRequestContext().getAuthorizer().getJwt() != null
        ? event.getRequestContext().getAuthorizer().getJwt()
        : null;

    if (jwt == null) {
      return null;
    }

    Map<String, String> claims = jwt.getClaims();
    if (claims == null || claims.isEmpty()) {
      claims = Collections.emptyMap();
    }

    String username = valueAsString(claims.get("preferred_username"));
    String subject = firstNonBlank(
        valueAsString(claims.get("sub")),
        username,
        valueAsString(claims.get("client_id")),
        valueAsString(claims.get("azp"))
    );
    if (subject == null || subject.isBlank()) {
      return null;
    }

    if (username == null || username.isBlank()) {
      username = subject;
    }

    Set<String> roles = firstNonEmptyClaimSet(
        firstNonEmptyClaimSet(
            csvToSet(valueAsString(claims.get("realm_access.roles"))),
            realmAccessRolesFromClaims(claims)
        ),
        csvToSet(valueAsString(claims.get("roles")))
    );

    Set<String> scopes = jwt != null && jwt.getScopes() != null
        ? new LinkedHashSet<>(jwt.getScopes())
        : Collections.emptySet();
    if (scopes.isEmpty()) {
      scopes = csvToSet(valueAsString(claims.get("scope")));
    }
    if (scopes.isEmpty()) {
      scopes = csvToSet(valueAsString(claims.get("permissions")));
    }

    return new AuthenticatedUserContext(
        subject,
        username,
        valueAsString(claims.get("tenant_id")),
        roles,
        scopes,
        valueAsString(claims.get("iss")),
        valueAsString(claims.get("aud"))
    );
  }

  public static String diagnostics(APIGatewayV2HTTPEvent event) {
    boolean hasRequestContext = event != null && event.getRequestContext() != null;
    boolean hasRequestAuthorizer = hasRequestContext && event.getRequestContext().getAuthorizer() != null;
    boolean hasJwtClaims = hasRequestAuthorizer
        && event.getRequestContext().getAuthorizer().getJwt() != null
        && event.getRequestContext().getAuthorizer().getJwt().getClaims() != null
        && !event.getRequestContext().getAuthorizer().getJwt().getClaims().isEmpty();
    boolean hasJwtSub = hasJwtClaims && valueAsString(event.getRequestContext().getAuthorizer().getJwt().getClaims().get("sub")) != null;

    return String.format(
        "hasRequestContext=%s, hasRequestAuthorizer=%s, hasJwtClaims=%s, hasJwtSub=%s",
        hasRequestContext,
        hasRequestAuthorizer,
        hasJwtClaims,
        hasJwtSub
    );
  }

  private static Set<String> realmAccessRolesFromClaims(Map<String, String> claims) {
    if (claims == null || claims.isEmpty()) {
      return Collections.emptySet();
    }

    String realmAccess = valueAsString(claims.get("realm_access"));
    if (realmAccess == null) {
      return Collections.emptySet();
    }

    try {
      JsonNode realmAccessNode = OBJECT_MAPPER.readTree(realmAccess);
      JsonNode rolesNode = realmAccessNode.path("roles");
      if (rolesNode.isMissingNode() || rolesNode.isNull()) {
        return Collections.emptySet();
      }

      Set<String> roles = new LinkedHashSet<>();
      if (rolesNode.isArray()) {
        rolesNode.forEach(item -> splitAndAdd(roles, item.asText("")));
      } else {
        splitAndAdd(roles, rolesNode.asText(""));
      }

      return roles.isEmpty() ? Collections.emptySet() : Collections.unmodifiableSet(roles);
    } catch (Exception ignored) {
      Matcher matcher = REALM_ACCESS_ROLES_PATTERN.matcher(realmAccess);
      if (!matcher.find()) {
        return Collections.emptySet();
      }

      return csvToSet(matcher.group(1).replace(' ', ','));
    }
  }

  private static void splitAndAdd(Set<String> output, String value) {
    if (value == null || value.isBlank()) {
      return;
    }

    Arrays.stream(value.split("[,\\s]+"))
        .map(String::trim)
        .filter(item -> !item.isBlank())
        .forEach(output::add);
  }

  private static String valueAsString(Object value) {
    if (value == null) {
      return null;
    }

    String text = String.valueOf(value).trim();
    return text.isEmpty() ? null : text;
  }

  private static Set<String> csvToSet(String value) {
    if (value == null || value.isBlank()) {
      return Collections.emptySet();
    }

    Set<String> result = new LinkedHashSet<>();
    Arrays.stream(value.split("[,\\s]+"))
        .map(String::trim)
        .filter(item -> !item.isBlank())
        .forEach(result::add);
    return Collections.unmodifiableSet(result);
  }

  private static Set<String> firstNonEmptyClaimSet(Set<String> primary, Set<String> fallback) {
    if (primary != null && !primary.isEmpty()) {
      return primary;
    }

    return fallback == null ? Collections.emptySet() : fallback;
  }

  private static String firstNonBlank(String... values) {
    if (values == null) {
      return null;
    }

    for (String value : values) {
      if (value != null && !value.isBlank()) {
        return value;
      }
    }

    return null;
  }
}
