package com.relogiosoft.awsdemo.common.http;

import com.amazonaws.services.lambda.runtime.events.APIGatewayV2HTTPResponse;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.datatype.jsr310.JavaTimeModule;

import java.time.Instant;
import java.util.Map;

public final class ApiResponseFactory {

  private static final ObjectMapper MAPPER = new ObjectMapper().registerModule(new JavaTimeModule());
  private static final Map<String, String> JSON_HEADERS = Map.of("Content-Type", "application/json");

  private ApiResponseFactory() {
  }

  public static APIGatewayV2HTTPResponse ok(Object body) {
    return json(200, body);
  }

  public static APIGatewayV2HTTPResponse badRequest(String path, String requestId, String detail) {
    return problem(400, "Bad Request", detail, "invalid_request", path, requestId);
  }

  public static APIGatewayV2HTTPResponse unauthorized(String path, String requestId, String detail) {
    return problem(401, "Unauthorized", detail, "unauthorized", path, requestId);
  }

  public static APIGatewayV2HTTPResponse forbidden(String path, String requestId, String detail) {
    return problem(403, "Forbidden", detail, "access_denied", path, requestId);
  }

  public static APIGatewayV2HTTPResponse notFound(String path, String requestId) {
    return problem(404, "Not Found", "The requested route does not exist.", "not_found", path, requestId);
  }

  public static APIGatewayV2HTTPResponse methodNotAllowed(String path, String requestId, String detail) {
    return problem(405, "Method Not Allowed", detail, "method_not_allowed", path, requestId);
  }

  public static APIGatewayV2HTTPResponse internalServerError(String path, String requestId) {
    return problem(500, "Internal Server Error", "The Lambda failed to process the request.", "internal_server_error", path, requestId);
  }

  private static APIGatewayV2HTTPResponse problem(
      int status,
      String title,
      String detail,
      String code,
      String path,
      String requestId
  ) {
    return json(
        status,
        new ProblemResponse(
            status,
            title,
            detail,
            code,
            Instant.now().toString(),
            path,
            requestId
        )
    );
  }

  private static APIGatewayV2HTTPResponse json(int statusCode, Object body) {
    APIGatewayV2HTTPResponse response = new APIGatewayV2HTTPResponse();
    response.setStatusCode(statusCode);
    response.setHeaders(JSON_HEADERS);
    response.setBody(writeJson(body));
    return response;
  }

  private static String writeJson(Object value) {
    try {
      return MAPPER.writeValueAsString(value);
    } catch (JsonProcessingException exception) {
      throw new IllegalStateException("Failed to serialize Lambda response body.", exception);
    }
  }
}
