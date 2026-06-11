CREATE TABLE IF NOT EXISTS weed_workers (
    id INT AUTO_INCREMENT PRIMARY KEY,

    citizenid VARCHAR(50) NOT NULL,

    field_id INT NOT NULL DEFAULT 1,

    status VARCHAR(50) DEFAULT 'idle',

    seeds INT DEFAULT 0,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS weed_plants (
    id INT AUTO_INCREMENT PRIMARY KEY,

    citizenid VARCHAR(50) NOT NULL,

    worker_id INT NOT NULL,

    x FLOAT NOT NULL,
    y FLOAT NOT NULL,
    z FLOAT NOT NULL,

    stage INT DEFAULT 1,

    planted_at BIGINT NOT NULL,

    harvested TINYINT DEFAULT 0
);

CREATE TABLE IF NOT EXISTS weed_worker_logs (
    id INT AUTO_INCREMENT PRIMARY KEY,

    worker_id INT NOT NULL,

    action VARCHAR(50),

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);