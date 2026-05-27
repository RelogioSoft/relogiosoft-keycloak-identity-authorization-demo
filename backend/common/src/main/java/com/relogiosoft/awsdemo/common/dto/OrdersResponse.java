package com.relogiosoft.awsdemo.common.dto;

import java.util.List;

public record OrdersResponse(
    String message,
    String subject,
    List<String> orders
) {
}
