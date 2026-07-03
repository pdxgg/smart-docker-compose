# Seata Docker Compose 部署

Seata 是分布式事务协调器，常用于 Spring Cloud Alibaba 微服务中的 AT、TCC、SAGA 等事务模式。正式环境建议使用 DB 存储模式，并接入 Nacos 做注册和配置。

## 启动前准备

1. 创建 Seata 数据库并导入：

```text
components/seata/sql/mysql-server.sql
```

2. 在 Nacos 中创建配置 `seataServer.properties`，至少包含：

```properties
service.vgroupMapping.default_tx_group=default
store.mode=db
```

3. 修改 `.env` 中的 MySQL、Nacos 和密码配置。

## 启动

```bash
cd components/seata
cp .env.example .env
mkdir -p logs
docker compose up -d
```

控制台：

```text
http://127.0.0.1:7091
```

健康检查：

```bash
curl -I http://127.0.0.1:7091
```

## 核心配置

| 配置 | 位置 | 说明 |
| --- | --- | --- |
| `seata.store.mode=db` | `resources/application.yml` | 事务状态存入 MySQL，正式环境推荐 |
| `STORE_DB_URL` | `.env` | Seata 事务表数据库地址 |
| `registry.type=nacos` | `resources/application.yml` | Seata Server 注册到 Nacos |
| `config.type=nacos` | `resources/application.yml` | Seata 从 Nacos 读取配置 |
| `8091` | `docker-compose.yml` | Seata 服务端口，业务应用连接使用 |
| `7091` | `docker-compose.yml` | Seata 控制台端口 |

## 业务服务配置示例

```yaml
seata:
  enabled: true
  application-id: order-service
  tx-service-group: default_tx_group
  registry:
    type: nacos
    nacos:
      server-addr: 127.0.0.1:8848
      username: nacos
      password: change_this_nacos_password
  config:
    type: nacos
    nacos:
      server-addr: 127.0.0.1:8848
      username: nacos
      password: change_this_nacos_password
```

## 正式环境注意事项

- 每个业务库都需要 `undo_log` 表，否则 AT 模式无法回滚。
- `tx-service-group` 必须和 Nacos 中 `service.vgroupMapping.*` 对应。
- Seata 的 MySQL 表要定期关注增长，异常事务需要及时处理。
- Seata Server 可以多实例部署，但数据库和注册中心必须稳定。
