# Nacos Docker Compose 部署

Nacos 通常作为 Spring Cloud Alibaba 的注册中心和配置中心。正式环境不要使用内置 Derby，建议使用外置 MySQL 或云数据库保存配置数据。

## 启动

```bash
cd components/nacos
cp .env.example .env
mkdir -p logs
docker compose up -d
```

控制台：

```text
http://127.0.0.1:8080/index.html
```

健康检查：

```bash
curl http://127.0.0.1:8080/nacos/actuator/health
```

## 核心配置

| 配置 | 位置 | 说明 |
| --- | --- | --- |
| `MODE=standalone` | `docker-compose.yml` | 单机模式，适合开发、小型部署和模板验证 |
| `SPRING_DATASOURCE_PLATFORM=mysql` | `docker-compose.yml` | 使用 MySQL 持久化配置 |
| `MYSQL_SERVICE_*` | `.env` | 外置 MySQL 地址、库名、账号、密码 |
| `NACOS_AUTH_ENABLE=true` | `.env` | 开启认证，正式环境必须开启 |
| `NACOS_AUTH_TOKEN` | `.env` | 鉴权 token，必须改为足够长的随机值 |
| `NACOS_AUTH_IDENTITY_KEY/VALUE` | `.env` | Nacos 服务端身份识别配置 |
| `./logs:/home/nacos/logs` | `docker-compose.yml` | 日志映射，便于排查启动和客户端连接问题 |

## MySQL 初始化

首次使用 MySQL 存储时，需要先创建数据库并导入 Nacos 官方数据库脚本。

```sql
CREATE DATABASE IF NOT EXISTS nacos_config DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER 'nacos'@'%' IDENTIFIED BY 'change_this_mysql_password';
GRANT ALL PRIVILEGES ON nacos_config.* TO 'nacos'@'%';
FLUSH PRIVILEGES;
```

然后从 Nacos 官方发布包或官方仓库获取 `mysql-schema.sql`，导入到 `nacos_config`。不要把业务库和 Nacos 配置库混用。

## Spring Cloud 使用示例

```yaml
spring:
  application:
    name: order-service
  cloud:
    nacos:
      discovery:
        server-addr: 127.0.0.1:8848
        username: nacos
        password: change_this_nacos_password
      config:
        server-addr: 127.0.0.1:8848
        username: nacos
        password: change_this_nacos_password
        file-extension: yaml
```

## 正式环境注意事项

- Nacos 3.x 控制台默认端口是 `8080`，服务端口是 `8848`，gRPC 端口是 `9848`。
- 正式环境推荐 Nacos 集群 + 外置 MySQL 主从或云 RDS。
- 不要使用默认密码，不要把控制台直接暴露公网。
- 需要监控 `logs/nacos.log`、`logs/start.out`、MySQL 连接池错误和客户端注册失败日志。
- 如果接入 Kubernetes，Nacos 本身可以容器化，但 MySQL 仍建议外置托管或专用数据库。
