# smart-docker-compose

常用中间件、数据库和基础组件的 Docker Compose 部署模板集合。每个组件独立成目录，包含可直接启动的 `docker-compose.yml`、示例环境变量、必要配置文件和 Markdown 使用说明。

## 目录

| 组件 | 路径 | 说明 |
| --- | --- | --- |
| MySQL 8 | [`components/mysql/MysqlReadme.md`](components/mysql/MysqlReadme.md) | 持久化数据、配置、日志，包含常用生产参数 |
| Redis 7 | [`components/redis/RedisReadme.md`](components/redis/RedisReadme.md) | AOF/RDB 持久化、密码认证、基础内存淘汰策略 |
| MinIO | [`components/minio/MinioReadme.md`](components/minio/MinioReadme.md) | S3 兼容对象存储，数据与配置持久化 |
| PostgreSQL + pgvector | [`components/pgvector/PgvectorReadme.md`](components/pgvector/PgvectorReadme.md) | 向量数据库示例，包含初始化 SQL |
| Elasticsearch + Kibana + Filebeat | [`components/elk/ElkReadme.md`](components/elk/ElkReadme.md) | 单节点日志检索方案，适合开发/小规模部署 |
| Nacos | [`components/nacos/NacosReadme.md`](components/nacos/NacosReadme.md) | 注册中心/配置中心，外置 MySQL 持久化 |
| Sentinel Dashboard | [`components/sentinel/SentinelReadme.md`](components/sentinel/SentinelReadme.md) | Sentinel 控制台容器化模板 |
| Spring Cloud Gateway | [`components/gateway/GatewayReadme.md`](components/gateway/GatewayReadme.md) | 网关应用容器化模板 |
| Seata | [`components/seata/SeataReadme.md`](components/seata/SeataReadme.md) | 分布式事务协调器，DB 存储模式 |
| RocketMQ | [`components/rocketmq/RocketmqReadme.md`](components/rocketmq/RocketmqReadme.md) | NameServer、Broker、Dashboard 单机模板 |
| Kafka | [`components/kafka/KafkaReadme.md`](components/kafka/KafkaReadme.md) | KRaft 单节点 Kafka 与 Kafka UI |
| Nginx | [`components/nginx/NginxReadme.md`](components/nginx/NginxReadme.md) | 反向代理、静态资源、HTTPS 配置模板 |

## 正式环境部署边界

Docker Compose 适合学习、开发、小型生产、单机私有化交付和中间件部署模板沉淀。对于正式生产环境，需要区分无状态服务和有状态服务：

- Spring Boot、Gateway、Nginx、Sentinel Dashboard 这类服务相对无状态，适合容器化，后续迁移到 Kubernetes 也比较自然。
- MySQL、Redis、Kafka、RocketMQ、Elasticsearch 这类组件有数据状态，核心风险在磁盘、复制、备份、恢复和故障切换，不应像普通应用一样随意扩缩容。
- 核心数据库在中大型生产环境中优先使用云托管服务，例如 RDS、云 Redis、云 Kafka，或者部署在专用服务器/虚拟机上，并做好主从、高可用、备份、监控和恢复演练。
- 数据库可以部署在 Kubernetes，但前提是团队具备成熟的 StatefulSet、PVC、StorageClass、Operator、备份恢复和故障切换能力。没有这些能力时，把核心数据库放进 K8s 反而会增加风险。
- 本项目中的数据库和消息中间件模板会重点写清楚数据目录映射、配置文件、账号密码、持久化、备份和正式环境注意事项。

## 使用方式

进入任意组件目录后：

```bash
cp .env.example .env
mkdir -p data logs conf
docker compose up -d
```

不同组件需要创建的目录略有区别，请以各组件 README 为准。

## 约定

- 所有密码、端口、容器名均放在 `.env` 中，不在 compose 文件中硬编码真实密码。
- 数据目录必须映射到宿主机，避免容器重建或重启后数据丢失。
- 配置文件单独挂载，便于上线后审计和调优。
- 示例偏向单机正式部署；集群、高可用和备份策略后续按组件逐步补充。

## 来源整理

第一版基于 `/Users/matianlong/docker-file` 中的现有 compose 文件整理，并去除了运行时数据目录、数据库数据文件和本机密钥类文件。
