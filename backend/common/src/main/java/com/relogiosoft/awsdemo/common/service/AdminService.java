package com.relogiosoft.awsdemo.common.service;

import com.relogiosoft.awsdemo.common.dto.AdminHealthResponse;

public class AdminService {

  public AdminHealthResponse getAdminHealth() {
    return new AdminHealthResponse(
        "UP",
        "admin"
    );
  }
}
