# Redis Docker Compose 部署

基于你原来的 `docker-redis-mysql.yml` 拆分整理，重点突出 Redis 数据持久化：AOF 追加日志、RDB 快照、数据目录映射和密码配置。

## 目录结构

```text
components/redis/
├── docker-compose.yml
├── .env.example
├── conf/
│   └── redis.conf
├── data/
└── logs/
```

## 启动

```bash
cd components/redis
cp .env.example .env
mkdir -p data logs conf
docker compose up -d
```

连接：

```bash
redis-cli -h 127.0.0.1 -p 6379 -a "$REDIS_PASSWORD"
```

## 核心配置说明

Redis 防止数据丢失的核心不是普通运行日志，而是持久化日志/快照：

- AOF：追加写命令日志，配置项是 `appendonly yes`，最关键。
- RDB：定时快照，配置项是 `save ...`，用于快速恢复。
- 数据目录映射：`./data:/data`，确保 AOF/RDB 文件落在宿主机。

| 配置 | 位置 | 说明 |
| --- | --- | --- |
| `./data:/data` | `docker-compose.yml` | Redis RDB/AOF 持久化目录 |
| `./conf/redis.conf:/usr/local/etc/redis/redis.conf` | `docker-compose.yml` | Redis 主配置文件 |
| `requirepass` | `docker-compose.yml` 启动命令 | 从 `.env` 注入密码，避免提交真实密码 |
| `maxmemory-policy allkeys-lru` | `conf/redis.conf` | 达到内存上限时按 LRU 淘汰全部 key |

### AOF 追加日志配置

核心配置在 `conf/redis.conf`：

```conf
appendonly yes
appendfilename "appendonly.aof"
appendfsync everysec
no-appendfsync-on-rewrite no
auto-aof-rewrite-percentage 100
auto-aof-rewrite-min-size 64mb
aof-use-rdb-preamble yes
```

配置含义：

- `appendonly yes`：开启 AOF。Redis 每次写操作都会追加到 AOF 日志，重启时通过回放日志恢复数据。
- `appendfsync everysec`：每秒刷盘一次，是生产常用折中；异常宕机最多可能丢约 1 秒写入。
- `appendfsync always`：每次写入都刷盘，数据更安全但性能更低，只有强一致要求时使用。
- `appendfsync no`：交给操作系统决定刷盘，性能高但丢数据窗口更大，不建议正式环境使用。
- `no-appendfsync-on-rewrite no`：AOF 重写期间仍按策略刷盘，降低 rewrite 期间宕机风险。
- `auto-aof-rewrite-*`：控制 AOF 自动重写，避免日志文件无限膨胀。
- `aof-use-rdb-preamble yes`：Redis 7 推荐配置，重写后的 AOF 恢复更快。

### RDB 快照配置

核心配置在 `conf/redis.conf`：

```conf
save 900 1
save 300 10
save 60 10000
stop-writes-on-bgsave-error yes
dbfilename dump.rdb
dir /data
```

配置含义：

- `save 900 1`：900 秒内至少 1 次写入就生成快照。
- `save 300 10`：300 秒内至少 10 次写入就生成快照。
- `save 60 10000`：60 秒内至少 10000 次写入就生成快照。
- `stop-writes-on-bgsave-error yes`：快照失败时停止写入，避免业务以为数据已持久化。
- `dir /data`：AOF/RDB 文件写入 `/data`，该目录已映射到宿主机 `./data`。

### 如何确认持久化已生效

```bash
docker compose exec redis redis-cli -a "$REDIS_PASSWORD" CONFIG GET appendonly
docker compose exec redis redis-cli -a "$REDIS_PASSWORD" CONFIG GET appendfsync
docker compose exec redis redis-cli -a "$REDIS_PASSWORD" INFO persistence
ls -lah data
```

正常情况下，`data/` 目录下会看到 `dump.rdb` 或 Redis 7 的 `appendonlydir/`。

## 正式环境注意事项

- 修改 `.env` 中的 `REDIS_PASSWORD`，不要使用示例密码。
- 不建议把 Redis 直接暴露到公网；如果必须暴露，应通过安全组/防火墙限制来源 IP。
- 根据机器内存调整 `REDIS_MAXMEMORY`，建议不要超过宿主机可用内存的 50%。
- 对数据安全要求较高时，保留 `appendonly yes` 和 `appendfsync everysec`；不要只依赖 RDB。
- macOS 上容器内无法可靠修改宿主机内核参数；Linux 生产环境建议在宿主机设置：

```bash
sysctl -w net.core.somaxconn=1024
echo never > /sys/kernel/mm/transparent_hugepage/enabled
```

## 备份示例

```bash
docker compose exec redis redis-cli -a "$REDIS_PASSWORD" BGSAVE
```
