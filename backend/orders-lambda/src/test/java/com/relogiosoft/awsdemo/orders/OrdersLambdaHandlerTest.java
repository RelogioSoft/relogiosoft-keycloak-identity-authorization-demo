package com.relogiosoft.awsdemo.orders;

import com.amazonaws.services.lambda.runtime.events.APIGatewayV2HTTPEvent;
import com.amazonaws.services.lambda.runtime.events.APIGatewayV2HTTPResponse;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;

import java.nio.charset.StandardCharsets;
import java.util.Base64;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;

class OrdersLambdaHandlerTest {

  private static final ObjectMapper OBJECT_MAPPER = new ObjectMapper();

  private final OrdersLambdaHandler handler = new OrdersLambdaHandler();

  @Test
  void postOrdersAcceptsEmptyBody() {
    APIGatewayV2HTTPResponse response = handler.handleRequest(authorizedPostRequest(null, null, false), null);

    assertEquals(200, response.getStatusCode());
  }

  @Test
  void postOrdersAcceptsValidJsonBody() {
    APIGatewayV2HTTPResponse response = handler.handleRequest(
        authorizedPostRequest("{\"note\":\"demo\"}", "application/json", false),
        null
    );

    assertEquals(200, response.getStatusCode());
  }

  @Test
  void postOrdersAcceptsValidBase64JsonBody() {
    String encodedBody = Base64.getEncoder().encodeToString("{\"note\":\"demo\"}".getBytes(StandardCharsets.UTF_8));

    APIGatewayV2HTTPResponse response = handler.handleRequest(
        authorizedPostRequest(encodedBody, "application/json", true),
        null
    );

    assertEquals(200, response.getStatusCode());
  }

  @Test
  void postOrdersRejectsMalformedJsonBody() throws Exception {
    APIGatewayV2HTTPResponse response = handler.handleRequest(
        authorizedPostRequest("{\"note\":", "application/json", false),
        null
    );

    assertBadRequest(response);
  }

  @Test
  void postOrdersRejectsUnexpectedProperties() throws Exception {
    APIGatewayV2HTTPResponse response = handler.handleRequest(
        authorizedPostRequest("{\"note\":\"demo\",\"extra\":true}", "application/json", false),
        null
    );

    assertBadRequest(response);
  }

  @Test
  void postOrdersRejectsUnsupportedContentType() throws Exception {
    APIGatewayV2HTTPResponse response = handler.handleRequest(
        authorizedPostRequest("{\"note\":\"demo\"}", "text/plain", false),
        null
    );

    assertBadRequest(response);
  }

  private void assertBadRequest(APIGatewayV2HTTPResponse response) throws Exception {
    assertEquals(400, response.getStatusCode());

    Map<String, Object> payload = OBJECT_MAPPER.readValue(response.getBody(), new TypeReference<>() {
    });
    assertEquals("Bad Request", payload.get("title"));
    assertEquals("invalid_request", payload.get("code"));
    assertEquals(
        "Request body must be valid application/json matching CreateOrderRequest.",
        payload.get("detail")
    );
  }

  private APIGatewayV2HTTPEvent authorizedPostRequest(String body, String contentType, boolean base64Encoded) {
    APIGatewayV2HTTPEvent event = new APIGatewayV2HTTPEvent();
    event.setRawPath("/orders");
    event.setBody(body);
    event.setIsBase64Encoded(base64Encoded);

    if (contentType != null) {
      event.setHeaders(Map.of("Content-Type", contentType));
    }

    APIGatewayV2HTTPEvent.RequestContext requestContext = new APIGatewayV2HTTPEvent.RequestContext();
    APIGatewayV2HTTPEvent.RequestContext.Http http = new APIGatewayV2HTTPEvent.RequestContext.Http();
    http.setMethod("POST");
    requestContext.setHttp(http);

    APIGatewayV2HTTPEvent.RequestContext.Authorizer authorizer = new APIGatewayV2HTTPEvent.RequestContext.Authorizer();
    APIGatewayV2HTTPEvent.RequestContext.Authorizer.JWT jwt =
        new APIGatewayV2HTTPEvent.RequestContext.Authorizer.JWT();
    jwt.setClaims(Map.of(
        "sub", "user-1",
        "preferred_username", "user1",
        "tenant_id", "tenantA",
        "realm_access.roles", "user"
    ));
    jwt.setScopes(java.util.List.of("orders:write"));
    authorizer.setJwt(jwt);
    requestContext.setAuthorizer(authorizer);
    event.setRequestContext(requestContext);

    return event;
  }
}
