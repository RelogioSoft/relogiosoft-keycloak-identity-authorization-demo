package com.relogiosoft.awsdemo.common.dto;

public record OrderCreatedResponse(
    String message,
    String subject,
    String createdAt
) {
}
