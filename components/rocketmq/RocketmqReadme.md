# RocketMQ Docker Compose 部署

RocketMQ 由 NameServer、Broker、Producer、Consumer 组成。本模板提供单机 NameServer + Broker + Dashboard，适合开发、小型部署和配置学习。

## 启动

```bash
cd components/rocketmq
cp .env.example .env
mkdir -p store logs/namesrv logs/broker
docker compose up -d
```

Dashboard：

```text
http://127.0.0.1:8088
```

## 核心配置

| 配置 | 位置 | 说明 |
| --- | --- | --- |
| `namesrv:9876` | `docker-compose.yml` | Broker 和 Dashboard 连接 NameServer |
| `brokerIP1` | `conf/broker.conf` | Broker 对客户端公布的地址，服务器部署必须改为宿主机内网 IP |
| `autoCreateTopicEnable=false` | `conf/broker.conf` | 生产环境不建议自动创建 Topic |
| `autoCreateSubscriptionGroup=false` | `conf/broker.conf` | 生产环境不建议自动创建消费组 |
| `flushDiskType` | `conf/broker.conf` | 刷盘策略，`ASYNC_FLUSH` 性能优先，`SYNC_FLUSH` 数据安全优先 |
| `./store:/home/rocketmq/store` | `docker-compose.yml` | 消息数据持久化目录 |
| `./logs:/home/rocketmq/logs` | `docker-compose.yml` | NameServer/Broker 日志 |

Dashboard 使用社区镜像，正式环境建议固定经过验证的版本或镜像 digest，不要长期使用 `latest`。

## Spring Boot 使用示例

```yaml
rocketmq:
  name-server: 127.0.0.1:9876
  producer:
    group: order-producer-group
    send-message-timeout: 3000
```

## 正式环境注意事项

- `brokerIP1` 是最容易配错的关键项。客户端必须能访问这个地址。
- 核心业务 Topic 建议提前创建并规划队列数，不依赖自动创建。
- 消息数据在 `store/`，必须监控磁盘容量和 IO。
- 单 Broker 没有高可用，正式环境建议至少多 Broker，或评估 DLedger/云 RocketMQ。
- 同步刷盘能降低宕机丢消息风险，但会增加延迟。
