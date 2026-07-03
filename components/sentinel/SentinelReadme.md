# Sentinel Dashboard Docker Compose 部署

Sentinel Dashboard 是控制台应用，用来查看流控、熔断、热点参数、系统规则等。Sentinel 规则真正生效在业务应用客户端中，Dashboard 不是数据面组件。

## 准备 Jar

从 Sentinel 官方 Release 下载 `sentinel-dashboard-*.jar`，放到：

```text
components/sentinel/app/sentinel-dashboard.jar
```

## 启动

```bash
cd components/sentinel
cp .env.example .env
mkdir -p logs
docker compose up -d --build
```

访问：

```text
http://127.0.0.1:8858
```

健康检查：

```bash
curl -I http://127.0.0.1:8858
```

## 核心配置

| 配置 | 位置 | 说明 |
| --- | --- | --- |
| `SENTINEL_PORT` | `.env` | Dashboard 端口，默认 `8858` |
| `SENTINEL_AUTH_USERNAME` | `.env` | 控制台登录用户名 |
| `SENTINEL_AUTH_PASSWORD` | `.env` | 控制台登录密码，正式环境必须修改 |
| `JAVA_OPTS` | `.env` | JVM 内存配置 |
| `./logs:/logs` | `docker-compose.yml` | 日志映射目录 |

## Spring Cloud 使用示例

业务服务需要配置 Sentinel transport，Dashboard 才能看到应用：

```yaml
spring:
  cloud:
    sentinel:
      transport:
        dashboard: 127.0.0.1:8858
        port: 8719
```

如果业务应用也跑在 Docker Compose 网络里，`dashboard` 应改为服务名，例如：

```yaml
spring:
  cloud:
    sentinel:
      transport:
        dashboard: sentinel-dashboard:8858
```

## 正式环境注意事项

- Dashboard 默认规则多存于内存，重启后可能丢失；正式环境建议把规则推送到 Nacos、Apollo、ZooKeeper 等数据源。
- 不要把 Dashboard 暴露公网，至少放在内网或 VPN 后。
- Sentinel 需要业务服务引入客户端依赖并暴露 transport 端口。
- 流控规则要按接口 QPS、线程数、RT、异常比例做压测后再上线。
