FROM eclipse-temurin:17-jre

WORKDIR /app

# Download the official sentinel-dashboard jar from the Sentinel release page
# and place it at app/sentinel-dashboard.jar before building.
COPY app/sentinel-dashboard.jar /app/sentinel-dashboard.jar

EXPOSE 8858

ENTRYPOINT ["sh", "-c", "java ${JAVA_OPTS} -Dserver.port=${SENTINEL_PORT:-8858} -Dcsp.sentinel.dashboard.server=127.0.0.1:${SENTINEL_PORT:-8858} -Dproject.name=sentinel-dashboard -Dsentinel.dashboard.auth.username=${SENTINEL_AUTH_USERNAME:-sentinel} -Dsentinel.dashboard.auth.password=${SENTINEL_AUTH_PASSWORD} -jar /app/sentinel-dashboard.jar"]
