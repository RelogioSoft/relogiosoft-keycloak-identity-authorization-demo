package com.relogiosoft.awsdemo.common.dto;

public record TenantOrdersResponse(
    String message,
    String requestedTenant,
    String tokenTenant,
    String subject
) {
}
