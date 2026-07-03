-- 建议导入足够数据后再手动执行。
-- lists 通常可从 sqrt(row_count) 开始估算，再结合查询延迟和召回率调优。

CREATE INDEX IF NOT EXISTS idx_knowledge_chunk_embedding
    ON knowledge_chunk
    USING ivfflat (embedding vector_cosine_ops)
    WITH (lists = 100);
