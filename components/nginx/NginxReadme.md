# Nginx Docker Compose 部署

Nginx 常用于反向代理、负载均衡、静态资源服务、HTTPS 入口和访问日志收集。

## 启动

```bash
cd components/nginx
cp .env.example .env
mkdir -p logs cache certs
docker compose up -d
```

访问：

```text
http://127.0.0.1/health
```

## 核心配置

| 配置 | 位置 | 说明 |
| --- | --- | --- |
| `nginx.conf` | `./nginx.conf` | Nginx 主配置，包含 worker、日志、gzip、请求体大小 |
| `templates/default.conf.template` | `./templates` | 站点配置模板，支持环境变量替换 |
| `UPSTREAM_HOST/PORT` | `.env` | 反向代理后端地址 |
| `SERVER_NAME` | `.env` | 域名 |
| `./logs:/var/log/nginx` | `docker-compose.yml` | access/error 日志映射 |
| `./html:/usr/share/nginx/html` | `docker-compose.yml` | 静态资源目录 |
| `./certs:/etc/nginx/certs` | `docker-compose.yml` | HTTPS 证书目录 |

## 反向代理 Gateway 示例

如果 Gateway 在宿主机 `8080`：

```env
UPSTREAM_HOST=host.docker.internal
UPSTREAM_PORT=8080
SERVER_NAME=api.example.com
```

如果 Gateway 和 Nginx 在同一个 Docker 网络，应使用服务名：

```env
UPSTREAM_HOST=gateway
UPSTREAM_PORT=8080
```

## HTTPS 配置示例

把证书放入：

```text
certs/fullchain.pem
certs/privkey.pem
```

然后在模板中增加 `listen 443 ssl;`：

```nginx
ssl_certificate /etc/nginx/certs/fullchain.pem;
ssl_certificate_key /etc/nginx/certs/privkey.pem;
ssl_protocols TLSv1.2 TLSv1.3;
```

## 正式环境注意事项

- 生产环境必须关闭版本暴露：`server_tokens off`。
- 根据接口需要设置 `client_max_body_size`，文件上传接口尤其要注意。
- access log 中已加入 upstream 响应时间，便于排查后端慢请求。
- HTTPS 证书不要提交 Git，`certs/` 只保留目录。
- 如果做负载均衡，`upstream backend` 可配置多个后端，并设置健康检查或接入 SLB。
