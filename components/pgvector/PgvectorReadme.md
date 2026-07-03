# PostgreSQL + pgvector Docker Compose 部署

基于你原来的 `docker-compose-pgvector.yaml` 整理，适合需要向量检索能力的知识库、RAG、语义搜索服务。

## 启动

```bash
cd components/pgvector
cp .env.example .env
mkdir -p data pgadmin-data initdb
docker compose up -d
```

连接：

```bash
psql -h 127.0.0.1 -p 5432 -U app_user -d app_vector
```

pgAdmin:

```text
http://127.0.0.1:5050
```

## 核心配置说明

| 配置 | 位置 | 说明 |
| --- | --- | --- |
| `pgvector/pgvector:pg16` | `docker-compose.yml` | PostgreSQL 16 + pgvector 扩展镜像 |
| `./data:/var/lib/postgresql/data` | `docker-compose.yml` | 数据持久化目录 |
| `./initdb:/docker-entrypoint-initdb.d` | `docker-compose.yml` | 首次初始化 SQL 目录 |
| `CREATE EXTENSION IF NOT EXISTS vector` | `initdb/001-init-pgvector.sql` | 开启 pgvector 扩展 |
| `embedding vector(1536)` | `initdb/001-init-pgvector.sql` | 默认适配 1536 维 embedding；如使用 1024 维模型请调整 |

## 正式环境注意事项

- 初始化 SQL 只会在 `data/` 为空时执行。
- `ivfflat` 索引建议在已有一定数据量后创建；数据太少时召回效果和规划器行为都可能不稳定。
- pgAdmin 是可选管理工具，正式环境建议不要暴露到公网。
- 根据模型维度修改 `knowledge_chunk.embedding` 的 vector 维度，例如 1024、1536、3072。
