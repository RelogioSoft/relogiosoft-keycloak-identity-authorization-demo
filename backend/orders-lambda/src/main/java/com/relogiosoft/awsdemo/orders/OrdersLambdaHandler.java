package com.relogiosoft.awsdemo.orders;

import com.amazonaws.services.lambda.runtime.Context;
import com.amazonaws.services.lambda.runtime.RequestHandler;
import com.amazonaws.services.lambda.runtime.events.APIGatewayV2HTTPEvent;
import com.amazonaws.services.lambda.runtime.events.APIGatewayV2HTTPResponse;
import com.relogiosoft.awsdemo.common.auth.AuthenticatedUserContext;
import com.relogiosoft.awsdemo.common.auth.AuthorizationUtils;
import com.relogiosoft.awsdemo.common.auth.AuthorizerContextExtractor;
import com.relogiosoft.awsdemo.common.dto.CreateOrderRequest;
import com.relogiosoft.awsdemo.common.http.ApiResponseFactory;
import com.relogiosoft.awsdemo.common.service.OrdersService;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.DeserializationFeature;
import com.fasterxml.jackson.databind.ObjectMapper;

import java.nio.charset.StandardCharsets;
import java.util.Base64;
import java.util.Map;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class OrdersLambdaHandler implements RequestHandler<APIGatewayV2HTTPEvent, APIGatewayV2HTTPResponse> {

  private static final System.Logger LOGGER = System.getLogger(OrdersLambdaHandler.class.getName());
  private static final Pattern TENANT_ROUTE = Pattern.compile("^/tenants/([^/]+)/orders$");
  private static final ObjectMapper OBJECT_MAPPER = new ObjectMapper()
      .configure(DeserializationFeature.FAIL_ON_UNKNOWN_PROPERTIES, true);
  private static final String CREATE_ORDER_REQUEST_ERROR =
      "Request body must be valid application/json matching CreateOrderRequest.";

  private final OrdersService ordersService = new OrdersService();

  @Override
  public APIGatewayV2HTTPResponse handleRequest(APIGatewayV2HTTPEvent event, Context context) {
    String path = rawPath(event);
    String requestId = context != null ? context.getAwsRequestId() : null;

    try {
      AuthenticatedUserContext user = AuthorizerContextExtractor.extract(event);
      if (user == null) {
        LOGGER.log(
            System.Logger.Level.WARNING,
            "Rejecting request without auth context for path {0}. hasAuthorizationHeader={1}, hasRequestAuthorizer={2}, diagnostics={3}",
            path,
            hasAuthorizationHeader(event),
            hasRequestAuthorizer(event),
            AuthorizerContextExtractor.diagnostics(event)
        );
        return ApiResponseFactory.unauthorized(path, requestId, "The token context is missing or incomplete.");
      }

      String method = httpMethod(event);
      if ("/orders".equals(path)) {
        return handleOrdersCollection(event, method, path, requestId, user);
      }

      Matcher tenantMatcher = TENANT_ROUTE.matcher(path);
      if (tenantMatcher.matches()) {
        return handleTenantOrders(method, path, requestId, tenantMatcher.group(1), user);
      }

      return ApiResponseFactory.notFound(path, requestId);
    } catch (Exception exception) {
      LOGGER.log(System.Logger.Level.ERROR, "Unhandled exception in orders Lambda.", exception);
      return ApiResponseFactory.internalServerError(path, requestId);
    }
  }

  private APIGatewayV2HTTPResponse handleOrdersCollection(
      APIGatewayV2HTTPEvent event,
      String method,
      String path,
      String requestId,
      AuthenticatedUserContext user
  ) {
    return switch (method) {
      case "GET" -> {
        if (!AuthorizationUtils.hasScope(user, "orders:read")) {
          LOGGER.log(System.Logger.Level.WARNING, "Denying GET /orders for subject {0}", user.subject());
          yield ApiResponseFactory.forbidden(path, requestId, "The caller is missing the orders:read scope.");
        }
        yield ApiResponseFactory.ok(ordersService.getOrders(user));
      }
      case "POST" -> {
        if (!AuthorizationUtils.hasScope(user, "orders:write")) {
          LOGGER.log(System.Logger.Level.WARNING, "Denying POST /orders for subject {0}", user.subject());
          yield ApiResponseFactory.forbidden(path, requestId, "The caller is missing the orders:write scope.");
        }
        APIGatewayV2HTTPResponse validationFailure = validateCreateOrderRequest(event, path, requestId);
        if (validationFailure != null) {
          yield validationFailure;
        }
        yield ApiResponseFactory.ok(ordersService.createOrder(user));
      }
      default -> ApiResponseFactory.methodNotAllowed(path, requestId, "Only GET and POST are supported for /orders.");
    };
  }

  private APIGatewayV2HTTPResponse handleTenantOrders(
      String method,
      String path,
      String requestId,
      String tenantId,
      AuthenticatedUserContext user
  ) {
    if (!"GET".equals(method)) {
      return ApiResponseFactory.methodNotAllowed(path, requestId, "Only GET is supported for tenant orders.");
    }

    if (!AuthorizationUtils.hasScope(user, "orders:read")) {
      LOGGER.log(System.Logger.Level.WARNING, "Denying tenant read without orders:read for subject {0}", user.subject());
      return ApiResponseFactory.forbidden(path, requestId, "The caller is missing the orders:read scope.");
    }

    if (!AuthorizationUtils.tenantMatches(user, tenantId)) {
      LOGGER.log(System.Logger.Level.WARNING, "Denying tenant mismatch requested={0} actual={1}", tenantId, user.tenantId());
      return ApiResponseFactory.forbidden(path, requestId, "The caller can access only orders for the tenant in the token context.");
    }

    return ApiResponseFactory.ok(ordersService.getTenantOrders(tenantId, user));
  }

  private String rawPath(APIGatewayV2HTTPEvent event) {
    return event != null && event.getRawPath() != null ? event.getRawPath() : "";
  }

  private String httpMethod(APIGatewayV2HTTPEvent event) {
    if (event != null && event.getRequestContext() != null && event.getRequestContext().getHttp() != null) {
      String method = event.getRequestContext().getHttp().getMethod();
      if (method != null && !method.isBlank()) {
        return method;
      }
    }

    if (event != null && event.getRouteKey() != null && event.getRouteKey().contains(" ")) {
      return event.getRouteKey().split(" ", 2)[0];
    }

    return "";
  }

  private boolean hasAuthorizationHeader(APIGatewayV2HTTPEvent event) {
    if (event == null || event.getHeaders() == null || event.getHeaders().isEmpty()) {
      return false;
    }

    return event.getHeaders().keySet().stream().anyMatch(key -> key != null && "authorization".equalsIgnoreCase(key));
  }

  private boolean hasRequestAuthorizer(APIGatewayV2HTTPEvent event) {
    return event != null
        && event.getRequestContext() != null
        && event.getRequestContext().getAuthorizer() != null;
  }

  private APIGatewayV2HTTPResponse validateCreateOrderRequest(APIGatewayV2HTTPEvent event, String path, String requestId) {
    if (event == null) {
      return null;
    }

    String body = decodedBody(event);
    if (body == null || body.isBlank()) {
      return null;
    }

    if (!hasJsonContentType(event)) {
      return ApiResponseFactory.badRequest(path, requestId, CREATE_ORDER_REQUEST_ERROR);
    }

    try {
      OBJECT_MAPPER.readValue(body, CreateOrderRequest.class);
      return null;
    } catch (JsonProcessingException exception) {
      LOGGER.log(System.Logger.Level.WARNING, "Rejecting invalid create-order payload: {0}", exception.getOriginalMessage());
      return ApiResponseFactory.badRequest(path, requestId, CREATE_ORDER_REQUEST_ERROR);
    } catch (IllegalArgumentException exception) {
      LOGGER.log(System.Logger.Level.WARNING, "Rejecting non-decodable base64 create-order payload: {0}", exception.getMessage());
      return ApiResponseFactory.badRequest(path, requestId, CREATE_ORDER_REQUEST_ERROR);
    }
  }

  private String decodedBody(APIGatewayV2HTTPEvent event) {
    String body = event.getBody();
    if (body == null) {
      return null;
    }

    if (!Boolean.TRUE.equals(event.getIsBase64Encoded())) {
      return body;
    }

    byte[] decoded = Base64.getDecoder().decode(body);
    return new String(decoded, StandardCharsets.UTF_8);
  }

  private boolean hasJsonContentType(APIGatewayV2HTTPEvent event) {
    if (event.getHeaders() == null || event.getHeaders().isEmpty()) {
      return true;
    }

    for (Map.Entry<String, String> entry : event.getHeaders().entrySet()) {
      if (entry.getKey() != null && "content-type".equalsIgnoreCase(entry.getKey())) {
        String value = entry.getValue();
        return value != null && value.toLowerCase().startsWith("application/json");
      }
    }

    return true;
  }
}
