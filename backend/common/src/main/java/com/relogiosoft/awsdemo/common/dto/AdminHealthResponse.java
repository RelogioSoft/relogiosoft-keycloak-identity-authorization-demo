package com.relogiosoft.awsdemo.common.dto;

public record AdminHealthResponse(
    String status,
    String securedBy
) {
}
