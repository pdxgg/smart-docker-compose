FROM eclipse-temurin:17-jre

WORKDIR /app

# Build your Spring Cloud Gateway project first, then copy the executable jar
# to app/gateway.jar before running docker compose build.
COPY app/gateway.jar /app/gateway.jar

EXPOSE 8080

ENTRYPOINT ["sh", "-c", "java ${JAVA_OPTS} -jar /app/gateway.jar"]
