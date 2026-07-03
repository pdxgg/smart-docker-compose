# Kafka Docker Compose 部署

本模板使用 Kafka KRaft 单节点模式，不依赖 ZooKeeper。适合开发、小型部署和学习 Kafka 核心配置。

## 启动

```bash
cd components/kafka
cp .env.example .env
mkdir -p data
docker compose up -d
```

Kafka UI：

```text
http://127.0.0.1:8089
```

## 核心配置

| 配置 | 位置 | 说明 |
| --- | --- | --- |
| `KAFKA_PROCESS_ROLES=broker,controller` | `docker-compose.yml` | KRaft 单节点同时承担 Broker 和 Controller |
| `KAFKA_ADVERTISED_LISTENERS` | `docker-compose.yml` | 客户端实际连接地址，服务器部署必须改成宿主机内网 IP/域名 |
| `KAFKA_LOG_DIRS=/var/lib/kafka/data` | `docker-compose.yml` | Kafka 数据目录 |
| `./data:/var/lib/kafka/data` | `docker-compose.yml` | 数据持久化映射 |
| `KAFKA_NUM_PARTITIONS=3` | `docker-compose.yml` | 默认分区数 |
| `KAFKA_LOG_RETENTION_HOURS=168` | `docker-compose.yml` | 日志保留 7 天 |
| `KAFKA_*_REPLICATION_FACTOR=1` | `docker-compose.yml` | 单节点模板只能设置为 1 |

## Spring Boot 使用示例

```yaml
spring:
  kafka:
    bootstrap-servers: 127.0.0.1:9092
    producer:
      acks: all
      retries: 3
    consumer:
      group-id: order-consumer
      auto-offset-reset: earliest
      enable-auto-commit: false
```

## 常用命令

```bash
docker compose exec kafka /opt/kafka/bin/kafka-topics.sh --bootstrap-server 127.0.0.1:9092 --list
docker compose exec kafka /opt/kafka/bin/kafka-topics.sh --bootstrap-server 127.0.0.1:9092 --create --topic order-events --partitions 3 --replication-factor 1
```

## 正式环境注意事项

- `KAFKA_ADVERTISED_LISTENERS` 是最核心配置，客户端必须能访问这里声明的地址。
- 单节点 Kafka 没有副本冗余，正式关键业务应使用多 Broker 集群，副本数至少 3。
- Kafka 数据目录必须使用稳定磁盘，监控磁盘容量、IO、分区数和消费延迟。
- Topic 的分区数和保留策略上线前要规划，不建议依赖默认值。
- UI 使用的是社区镜像，正式环境应限制访问来源或加认证代理。
