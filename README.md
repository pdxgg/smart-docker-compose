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
