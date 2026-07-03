CREATE EXTENSION IF NOT EXISTS vector;

CREATE TABLE IF NOT EXISTS knowledge_document (
    id BIGSERIAL PRIMARY KEY,
    title VARCHAR(500) NOT NULL,
    file_name VARCHAR(255) NOT NULL,
    file_path VARCHAR(1000),
    file_type VARCHAR(50) NOT NULL,
    file_size BIGINT,
    description TEXT,
    category VARCHAR(100),
    tags TEXT[],
    upload_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    update_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    is_active BOOLEAN DEFAULT TRUE,
    is_vectorized BOOLEAN DEFAULT FALSE,
    vectorization_status VARCHAR(50) DEFAULT 'pending',
    error_message TEXT,
    created_by VARCHAR(100),
    chunk_count INT DEFAULT 0,
    version INT DEFAULT 1
);

CREATE TABLE IF NOT EXISTS knowledge_chunk (
    id BIGSERIAL PRIMARY KEY,
    document_id BIGINT NOT NULL,
    chunk_index INT NOT NULL,
    content TEXT NOT NULL,
    embedding vector(1536),
    metadata JSONB,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (document_id) REFERENCES knowledge_document(id) ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_knowledge_document_file_type ON knowledge_document(file_type);
CREATE INDEX IF NOT EXISTS idx_knowledge_document_category ON knowledge_document(category);
CREATE INDEX IF NOT EXISTS idx_knowledge_document_is_active ON knowledge_document(is_active);
CREATE INDEX IF NOT EXISTS idx_knowledge_document_is_vectorized ON knowledge_document(is_vectorized);
CREATE INDEX IF NOT EXISTS idx_knowledge_chunk_document_id ON knowledge_chunk(document_id);
CREATE INDEX IF NOT EXISTS idx_knowledge_chunk_content_fulltext
    ON knowledge_chunk USING gin(to_tsvector('simple', content));

CREATE OR REPLACE FUNCTION update_update_time()
RETURNS TRIGGER AS $$
BEGIN
    NEW.update_time = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trigger_update_knowledge_document_time ON knowledge_document;
CREATE TRIGGER trigger_update_knowledge_document_time
    BEFORE UPDATE ON knowledge_document
    FOR EACH ROW
    EXECUTE FUNCTION update_update_time();

COMMENT ON TABLE knowledge_document IS '知识库文档表';
COMMENT ON TABLE knowledge_chunk IS '知识库文档块表，包含向量嵌入';
COMMENT ON COLUMN knowledge_chunk.embedding IS '文档块向量嵌入，默认 1536 维';
