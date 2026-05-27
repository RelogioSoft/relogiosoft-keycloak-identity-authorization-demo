FROM quay.io/keycloak/keycloak:26.0

USER root

COPY realm-template.json /opt/keycloak/templates/realm-template.json
COPY docker-entrypoint.sh /opt/keycloak/bin/demo-entrypoint.sh
RUN chmod +x /opt/keycloak/bin/demo-entrypoint.sh

USER keycloak
ENTRYPOINT ["/opt/keycloak/bin/demo-entrypoint.sh"]
