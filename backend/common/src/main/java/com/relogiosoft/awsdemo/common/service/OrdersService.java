package com.relogiosoft.awsdemo.common.service;

import com.relogiosoft.awsdemo.common.auth.AuthenticatedUserContext;
import com.relogiosoft.awsdemo.common.dto.OrderCreatedResponse;
import com.relogiosoft.awsdemo.common.dto.OrdersResponse;
import com.relogiosoft.awsdemo.common.dto.TenantOrdersResponse;

import java.time.Instant;
import java.util.List;

public class OrdersService {

  public OrdersResponse getOrders(AuthenticatedUserContext user) {
    return new OrdersResponse(
        "Read orders allowed",
        user.subject(),
        List.of("order-100", "order-101")
    );
  }

  public OrderCreatedResponse createOrder(AuthenticatedUserContext user) {
    return new OrderCreatedResponse(
        "Write orders allowed",
        user.subject(),
        Instant.now().toString()
    );
  }

  public TenantOrdersResponse getTenantOrders(String tenantId, AuthenticatedUserContext user) {
    return new TenantOrdersResponse(
        "Tenant orders allowed",
        tenantId,
        user.tenantId(),
        user.subject()
    );
  }
}
