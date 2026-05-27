package com.relogiosoft.awsdemo.admin;

import com.amazonaws.services.lambda.runtime.Context;
import com.amazonaws.services.lambda.runtime.RequestHandler;
import com.amazonaws.services.lambda.runtime.events.APIGatewayV2HTTPEvent;
import com.amazonaws.services.lambda.runtime.events.APIGatewayV2HTTPResponse;
import com.relogiosoft.awsdemo.common.auth.AuthenticatedUserContext;
import com.relogiosoft.awsdemo.common.auth.AuthorizationUtils;
import com.relogiosoft.awsdemo.common.auth.AuthorizerContextExtractor;
import com.relogiosoft.awsdemo.common.http.ApiResponseFactory;
import com.relogiosoft.awsdemo.common.service.AdminService;

public class AdminLambdaHandler implements RequestHandler<APIGatewayV2HTTPEvent, APIGatewayV2HTTPResponse> {

  private static final System.Logger LOGGER = System.getLogger(AdminLambdaHandler.class.getName());

  private final AdminService adminService = new AdminService();

  @Override
  public APIGatewayV2HTTPResponse handleRequest(APIGatewayV2HTTPEvent event, Context context) {
    String path = event != null && event.getRawPath() != null ? event.getRawPath() : "";
    String requestId = context != null ? context.getAwsRequestId() : null;

    try {
      if (!"/admin/health".equals(path)) {
        return ApiResponseFactory.notFound(path, requestId);
      }

      String method = event != null && event.getRequestContext() != null && event.getRequestContext().getHttp() != null
          ? event.getRequestContext().getHttp().getMethod()
          : "";
      if (!"GET".equals(method)) {
        return ApiResponseFactory.methodNotAllowed(path, requestId, "Only GET is supported for /admin/health.");
      }

      AuthenticatedUserContext user = AuthorizerContextExtractor.extract(event);
      if (user == null) {
        LOGGER.log(
            System.Logger.Level.WARNING,
            "Rejecting admin request without auth context. hasAuthorizationHeader={0}, hasRequestAuthorizer={1}, diagnostics={2}",
            hasAuthorizationHeader(event),
            hasRequestAuthorizer(event),
            AuthorizerContextExtractor.diagnostics(event)
        );
        return ApiResponseFactory.unauthorized(path, requestId, "The token context is missing or incomplete.");
      }

      if (!AuthorizationUtils.hasRole(user, "admin")) {
        LOGGER.log(System.Logger.Level.WARNING, "Denying admin health for subject {0}", user.subject());
        return ApiResponseFactory.forbidden(path, requestId, "The caller is missing the admin role.");
      }

      return ApiResponseFactory.ok(adminService.getAdminHealth());
    } catch (Exception exception) {
      LOGGER.log(System.Logger.Level.ERROR, "Unhandled exception in admin Lambda.", exception);
      return ApiResponseFactory.internalServerError(path, requestId);
    }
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
}
