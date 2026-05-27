package com.relogiosoft.awsdemo.common.auth;

import java.util.Set;

public record AuthenticatedUserContext(
    String subject,
    String username,
    String tenantId,
    Set<String> roles,
    Set<String> scopes,
    String issuer,
    String audience
) {
}
