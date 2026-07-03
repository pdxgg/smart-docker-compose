# Elasticsearch + Kibana + Filebeat Docker Compose 部署

基于你原来的 `docker-compose-es.yaml` 和 `filebeat.yml` 整理。核心目标是把 Elasticsearch、Kibana、Filebeat 三个组件连起来，并说明 Spring Boot/Spring Cloud 应用如何输出日志、Filebeat 如何采集过滤、最后如何在 Kibana 查询。

## 启动

```bash
cd components/elk
cp .env.example .env
mkdir -p es-data app-logs
docker compose up -d
```

访问：

- Elasticsearch: `http://127.0.0.1:9200`
- Kibana: `http://127.0.0.1:5601`

## 核心配置说明

### 1. 三个组件如何连接

数据链路：

```text
Spring Boot/Spring Cloud 日志文件
  -> Filebeat 读取 /var/log/myapp/*.log
  -> Elasticsearch 保存 smart-app-* 索引
  -> Kibana Discover 查询日志
```

| 配置 | 位置 | 说明 |
| --- | --- | --- |
| `discovery.type=single-node` | `docker-compose.yml` | 单节点运行模式 |
| `xpack.security.enabled=false` | `docker-compose.yml` | 关闭安全认证，方便内网或开发环境使用 |
| `ES_JAVA_OPTS` | `.env` | JVM 堆内存配置 |
| `./es-data:/usr/share/elasticsearch/data` | `docker-compose.yml` | ES 数据持久化目录 |
| `/var/lib/docker/containers` | `docker-compose.yml` | Filebeat 读取 Docker 容器 JSON 日志 |
| `./app-logs:/var/log/myapp` | `docker-compose.yml` | 额外应用日志目录 |
| `ELASTICSEARCH_HOSTS=http://elasticsearch:9200` | `docker-compose.yml` | Kibana 通过 Docker 网络访问 Elasticsearch |
| `output.elasticsearch.hosts=["http://elasticsearch:9200"]` | `filebeat.yml` | Filebeat 将日志写入 Elasticsearch |

### 2. Spring Boot / Spring Cloud 日志输出

推荐让应用同时输出控制台日志和文件日志。控制台日志适合 Docker 标准输出，文件日志适合 Filebeat 明确采集。

最简单的 `application.yml` 示例见：

```text
components/elk/examples/springboot/application.yml
```

核心配置：

```yaml
logging:
  file:
    name: ./logs/app.log
  logback:
    rollingpolicy:
      file-name-pattern: ./logs/app.%d{yyyy-MM-dd}.%i.log
      max-file-size: 100MB
      max-history: 30
```

更完整的 `logback-spring.xml` 示例见：

```text
components/elk/examples/springboot/logback-spring.xml
```

如果 Spring Boot 应用也用 Docker Compose 部署，需要把应用日志目录映射到 ELK 目录的 `app-logs`，例如：

```yaml
services:
  app:
    image: your-spring-app:latest
    environment:
      LOG_PATH: /app/logs
    volumes:
      - ../elk/app-logs:/app/logs
```

这样应用写入 `/app/logs/app.log`，宿主机实际落到 `components/elk/app-logs/app.log`，Filebeat 会从 `/var/log/myapp/*.log` 采集。

### 3. Filebeat 如何采集和过滤

核心配置在 `filebeat.yml`：

```yaml
filebeat.inputs:
  - type: filestream
    id: app-logs
    paths:
      - /var/log/myapp/*.log
    parsers:
      - multiline:
          pattern: '^[0-9]{4}-[0-9]{2}-[0-9]{2}'
          negate: true
          match: after
```

说明：

- `paths`：采集 Spring 应用日志文件。
- `multiline`：把 Java 异常堆栈合并为一条日志，避免一行异常被拆成几十条。
- `fields.project` / `fields.environment`：给日志打项目和环境标签，便于 Kibana 过滤。
- `drop_event`：当前示例过滤 `/actuator/health` 和 `/actuator/prometheus`，减少无意义健康检查日志。

当前日志索引名：

```text
smart-app-%{[agent.version]}-%{+yyyy.MM.dd}
```

在 Kibana 中通常搜索 `smart-app-*`。

### 4. 如何查看日志

1. 打开 Kibana：`http://127.0.0.1:5601`。
2. 进入 `Stack Management` -> `Data Views`。
3. 创建 Data View：`smart-app-*`。
4. 时间字段选择 `@timestamp`。
5. 进入 `Discover`，选择刚创建的 `smart-app-*`。
6. 常用查询：

```text
message : "NullPointerException"
fields.project : "smart-app"
fields.environment : "production"
message : "ERROR"
```

如果没有日志，先检查：

```bash
docker compose ps
docker compose logs -f filebeat
curl http://127.0.0.1:9200/_cat/indices?v
ls -lah app-logs
```

## 正式环境注意事项

- `xpack.security.enabled=false` 不适合公网环境；正式暴露前应启用认证和 TLS。
- Linux 宿主机通常需要设置：

```bash
sysctl -w vm.max_map_count=262144
```

- Filebeat 读取 Docker 日志需要挂载 Docker socket 和容器日志目录，生产环境要控制宿主机权限。
- 单节点 ES 不适合承载关键大规模日志；后续可扩展为多节点和 ILM 策略。
- 生产环境建议把 `project`、`environment`、`service` 等字段规范化，后续排查问题会更高效。
