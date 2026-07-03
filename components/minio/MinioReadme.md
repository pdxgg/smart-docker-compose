# MinIO Docker Compose 部署

MinIO 是兼容 S3 API 的对象存储，适合保存图片、附件、备份文件、模型文件等对象数据。

## 目录结构

```text
components/minio/
├── docker-compose.yml
├── .env.example
├── data/
└── config/
```

## 启动

```bash
cd components/minio
cp .env.example .env
mkdir -p data config
docker compose up -d
```

访问：

- S3 API: `http://127.0.0.1:9000`
- Console: `http://127.0.0.1:9001`

## 核心配置说明

| 配置 | 位置 | 说明 |
| --- | --- | --- |
| `./data:/data` | `docker-compose.yml` | 对象数据持久化目录 |
| `./config:/root/.minio` | `docker-compose.yml` | MinIO 配置持久化目录 |
| `MINIO_ROOT_USER` | `.env` | 管理员 Access Key，生产环境必须修改 |
| `MINIO_ROOT_PASSWORD` | `.env` | 管理员 Secret Key，至少 8 位，生产环境必须使用强密码 |
| `MINIO_SERVER_URL` | `.env` | 外部访问地址，反向代理或域名部署时需要配置 |
| `MINIO_BROWSER_REDIRECT_URL` | `.env` | Console 外部访问地址 |

## 正式环境注意事项

- 单节点单磁盘适合开发、小规模服务或边缘部署；关键业务建议使用 MinIO 分布式部署或云对象存储。
- 不要直接使用 root 账号给业务系统访问，建议进入控制台创建专用用户和 bucket policy。
- 如果通过 Nginx/Traefik 暴露服务，需要同时代理 API 端口 `9000` 和 Console 端口 `9001`。
- 对公网开放前必须启用 HTTPS，并限制管理后台访问来源。
- 定期备份 `data/`，对象存储误删通常无法从容器层自动恢复。

## 健康检查

```bash
curl http://127.0.0.1:9000/minio/health/live
```
