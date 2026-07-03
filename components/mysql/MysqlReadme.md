# MySQL 8 Docker Compose 部署

基于你原来的 `docker-redis-mysql.yml` 拆分整理，重点突出账号密码、数据映射、配置文件映射、binlog 和 Canal 所需的 ROW 日志格式。

## 目录结构

```text
components/mysql/
├── docker-compose.yml
├── .env.example
├── conf.d/
│   └── my.cnf
├── initdb/
│   └── 001-create-app-database.sql
├── data/
└── logs/
```

`data/` 和 `logs/` 是运行时目录，不建议提交到 Git。

## 启动

```bash
cd components/mysql
cp .env.example .env
mkdir -p data logs conf.d initdb
docker compose up -d
```

查看状态：

```bash
docker compose ps
docker compose logs -f mysql
```

连接：

```bash
mysql -h 127.0.0.1 -P 3306 -u root -p
```

## 核心配置说明

### 1. 账号密码配置

账号密码在 `.env` 中配置，`docker-compose.yml` 只读取变量，不写死真实密码：

```env
MYSQL_ROOT_PASSWORD=change_this_root_password
MYSQL_DATABASE=app
MYSQL_USER=app_user
MYSQL_PASSWORD=change_this_app_password
```

含义：

- `MYSQL_ROOT_PASSWORD`：root 管理员密码，正式环境必须改成强密码。
- `MYSQL_DATABASE`：首次初始化时自动创建的业务库。
- `MYSQL_USER` / `MYSQL_PASSWORD`：业务系统使用的普通账号，日常应用不要直接使用 root。
- `MYSQL_ROOT_HOST=%`：允许 root 远程连接。正式环境建议配合防火墙限制来源 IP，或改成具体内网地址。

### 2. 数据、日志、配置映射

| 配置 | 位置 | 说明 |
| --- | --- | --- |
| `./data:/var/lib/mysql` | `docker-compose.yml` | 数据持久化目录，容器重建后数据仍保留 |
| `./logs:/var/log/mysql` | `docker-compose.yml` | MySQL 日志目录映射 |
| `./conf.d:/etc/mysql/conf.d` | `docker-compose.yml` | 自定义配置挂载目录 |
| `./initdb:/docker-entrypoint-initdb.d` | `docker-compose.yml` | 首次初始化 SQL 目录，只在 `data/` 为空时执行 |

最关键的是 `./data:/var/lib/mysql`。数据库表数据、系统库、redo/undo、binlog 都会落到这个目录，容器删除重建不会丢数据。

### 3. Binlog 和 Canal 配置

Canal 这类 CDC 工具依赖 MySQL binlog，核心配置在 `conf.d/my.cnf`：

| 配置 | 推荐值 | 说明 |
| --- | --- | --- |
| `server-id` | `1` | MySQL 实例唯一 ID，主从或多实例时不能重复 |
| `log-bin` | `mysql-bin` | 开启 binlog，文件写入 `/var/lib/mysql`，也就是宿主机 `./data` |
| `binlog-format` | `ROW` | Canal 必须使用 ROW，才能拿到行级变更 |
| `binlog-row-image` | `FULL` | Canal 推荐 FULL，UPDATE/DELETE 时字段最完整 |
| `binlog_expire_logs_seconds` | `604800` | binlog 保留时间，当前为 7 天 |
| `sync_binlog` | `1` | 每次事务提交同步 binlog，降低异常宕机丢日志风险 |
| `innodb_flush_log_at_trx_commit` | `1` | 每次提交刷 InnoDB redo，数据安全优先 |

确认 binlog 是否开启：

```sql
SHOW VARIABLES LIKE 'log_bin';
SHOW VARIABLES LIKE 'binlog_format';
SHOW VARIABLES LIKE 'binlog_row_image';
SHOW MASTER STATUS;
```

为 Canal 创建账号示例：

```sql
CREATE USER 'canal'@'%' IDENTIFIED BY 'change_this_canal_password';
GRANT SELECT, REPLICATION SLAVE, REPLICATION CLIENT ON *.* TO 'canal'@'%';
FLUSH PRIVILEGES;
```

Canal 连接时需要关注：

- MySQL 地址：宿主机访问用 `127.0.0.1:3306`，同 Docker 网络访问用服务名 `mysql:3306`。
- Canal 账号：使用上面的 `canal` 用户，不要直接使用 root。
- 日志格式：必须确认 `binlog_format=ROW`，否则无法稳定采集行级变更。
- 位点文件：`SHOW MASTER STATUS` 里的 `File` 和 `Position` 可用于排查同步位点。

### 4. 默认事务隔离级别

MySQL 默认事务隔离级别是 `REPEATABLE-READ`。本模板在 `conf.d/my.cnf` 中显式写出，方便审计：

```conf
[mysqld]
transaction-isolation = REPEATABLE-READ
```

配置字段：

```conf
transaction-isolation = REPEATABLE-READ
```

可选值和区别：

| 配置值 | SQL 写法 | 脏读 | 不可重复读 | 幻读/锁影响 | 典型使用场景 |
| --- | --- | --- | --- | --- | --- |
| `READ-UNCOMMITTED` | `READ UNCOMMITTED` | 可能出现 | 可能出现 | 可能出现 | 几乎不用于正式业务，最多用于极少数临时分析 |
| `READ-COMMITTED` | `READ COMMITTED` | 避免 | 可能出现 | 间隙锁影响较小，并发更友好 | 常见互联网业务、订单、库存、流水类系统可评估使用 |
| `REPEATABLE-READ` | `REPEATABLE READ` | 避免 | 避免 | MySQL 默认值，InnoDB 通过 MVCC/Next-Key Lock 处理幻读，但部分范围更新可能锁更多记录 | 默认推荐，适合大多数 MySQL 业务 |
| `SERIALIZABLE` | `SERIALIZABLE` | 避免 | 避免 | 隔离最严格，读写更容易互相阻塞，并发性能最低 | 强一致、低并发、对并发写入非常敏感的特殊场景 |

简单理解：

- `READ-UNCOMMITTED`：能读到别人还没提交的数据，数据可能随后回滚，不适合正式业务。
- `READ-COMMITTED`：每条 SQL 读取执行时已经提交的数据，Oracle/PostgreSQL 默认接近这个级别；并发友好，但同一事务内重复查询结果可能变化。
- `REPEATABLE-READ`：同一事务内多次普通查询看到一致快照，是 MySQL 默认级别；范围更新、唯一键冲突等场景会涉及更多锁行为。
- `SERIALIZABLE`：把并发事务尽量变成串行效果，安全但慢，容易等待锁。

选择建议：

- 不确定时使用默认 `REPEATABLE-READ`。
- 如果业务经常出现范围更新、插入等待、间隙锁导致的锁等待，可评估改为 `READ-COMMITTED`。
- 如果使用 Spring 事务注解或连接池设置了隔离级别，应用侧配置可能覆盖数据库默认值。

修改配置文件后需要重启 MySQL 才会作为默认值生效：

```bash
docker compose restart mysql
```

查看当前隔离级别：

```sql
SELECT @@global.transaction_isolation;
SELECT @@session.transaction_isolation;
SHOW VARIABLES LIKE 'transaction_isolation';
```

临时修改全局默认值，重启后会恢复为配置文件中的值：

```sql
SET GLOBAL transaction_isolation = 'READ-COMMITTED';
```

只修改当前连接会话：

```sql
SET SESSION transaction_isolation = 'READ-COMMITTED';
```

只修改下一次事务：

```sql
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
START TRANSACTION;
```

注意：如果 Spring Boot/Spring Cloud 项目在代码或连接池中设置了事务隔离级别，应用侧设置可能覆盖数据库默认值。

### 5. 其他常用数据库参数

| 配置 | 位置 | 说明 |
| --- | --- | --- |
| `lower_case_table_names=1` | `conf.d/my.cnf` | 表名大小写不敏感，兼容 macOS/Windows 开发习惯；生产初始化后不要再改 |
| `character-set-server=utf8mb4` | `conf.d/my.cnf` | 默认使用 `utf8mb4`，支持 emoji 和完整 Unicode |
| `max_allowed_packet=128M` | `conf.d/my.cnf` | 支持较大的 SQL 包或字段内容 |
| `default_authentication_plugin=mysql_native_password` | `conf.d/my.cnf` | 兼容部分旧客户端；确认客户端支持 `caching_sha2_password` 后可移除 |

## 正式环境注意事项

- 第一次启动前修改 `.env` 中的 `MYSQL_ROOT_PASSWORD`、`MYSQL_USER`、`MYSQL_PASSWORD`。
- 对外暴露 `3306` 前，应使用防火墙限制来源 IP；更推荐只在内网或 Docker 网络中访问。
- `lower_case_table_names` 只能在初始化数据目录前确定，已有 `data/` 后不要修改。
- `initdb/` 中的 SQL 只会在 `data/` 为空的首次初始化时执行。
- 如果要接 Canal，必须在 MySQL 初始化前或重启后确认 `binlog-format=ROW` 已生效。
- binlog 会占用磁盘，按业务恢复窗口调整 `binlog_expire_logs_seconds`。
- 定期备份建议使用 `mysqldump` 或物理备份工具，不要直接复制运行中的 `data/` 目录。

## 备份示例

```bash
docker compose exec mysql mysqldump -uroot -p"$MYSQL_ROOT_PASSWORD" --single-transaction --routines --triggers app > backup/app.sql
```
