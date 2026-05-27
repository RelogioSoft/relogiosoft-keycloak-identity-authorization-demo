package com.relogiosoft.awsdemo.common.http;

public record ProblemResponse(
    int status,
    String title,
    String detail,
    String code,
    String timestamp,
    String path,
    String requestId
) {
}
