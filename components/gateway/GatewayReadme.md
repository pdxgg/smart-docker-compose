# Spring Cloud Gateway Docker Compose 部署模板

Gateway 不是独立中间件镜像，而是你的 Spring Boot/Spring Cloud 网关应用。这个目录提供通用 Dockerfile 和 Compose 运行模板。

## 准备 Jar

先在网关项目中打包：

```bash
mvn clean package -DskipTests
```

把可执行 Jar 放到：

```text
components/gateway/app/gateway.jar
```

## 启动

```bash
cd components/gateway
cp .env.example .env
mkdir -p logs
docker compose up -d --build
```

健康检查：

```bash
curl http://127.0.0.1:8080/actuator/health
```

## 核心配置

| 配置 | 位置 | 说明 |
| --- | --- | --- |
| `GATEWAY_PORT` | `.env` | 宿主机暴露端口，容器内默认 `8080` |
| `JAVA_OPTS` | `.env` | JVM 内存参数 |
| `SPRING_PROFILES_ACTIVE` | `.env` | Spring Profile |
| `NACOS_SERVER_ADDR` | `.env` | 注册中心/配置中心地址 |
| `SENTINEL_DASHBOARD` | `.env` | Sentinel Dashboard 地址 |
| `./logs:/app/logs` | `docker-compose.yml` | 应用日志目录 |

## application.yml 示例

```yaml
server:
  port: 8080

spring:
  application:
    name: gateway-service
  cloud:
    nacos:
      discovery:
        server-addr: ${NACOS_SERVER_ADDR}
        username: ${NACOS_USERNAME}
        password: ${NACOS_PASSWORD}
    sentinel:
      transport:
        dashboard: ${SENTINEL_DASHBOARD}
    gateway:
      discovery:
        locator:
          enabled: true
          lower-case-service-id: true
      routes:
        - id: user-service
          uri: lb://user-service
          predicates:
            - Path=/user/**
          filters:
            - StripPrefix=1

management:
  endpoints:
    web:
      exposure:
        include: health,info,gateway
```

## 正式环境注意事项

- Gateway 是入口服务，建议前面再放 Nginx 或 SLB 做 HTTPS、限流和访问日志。
- 对外接口需要配置鉴权、跨域、黑白名单、请求体大小限制和超时。
- 使用 `lb://service-name` 时必须保证 Nacos 注册正常。
- 暴露 `/actuator/gateway` 前要做权限控制，避免路由信息泄露。
