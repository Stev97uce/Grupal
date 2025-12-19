-- Crear base de datos si no existe
CREATE DATABASE IF NOT EXISTS visitor_counter;
USE visitor_counter;

-- Tabla de visitas
CREATE TABLE IF NOT EXISTS visitors (
    id INT AUTO_INCREMENT PRIMARY KEY,
    count INT NOT NULL DEFAULT 0,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Insertar registro inicial
INSERT INTO visitors (count) VALUES (0);

-- Tabla de logs de visitas (opcional, para auditoría)
CREATE TABLE IF NOT EXISTS visitor_logs (
    id INT AUTO_INCREMENT PRIMARY KEY,
    action VARCHAR(50) NOT NULL,
    previous_count INT,
    new_count INT,
    ip_address VARCHAR(45),
    user_agent TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Crear índices
CREATE INDEX idx_created_at ON visitor_logs(created_at);
CREATE INDEX idx_action ON visitor_logs(action);

-- Otorgar permisos al usuario de la aplicación
GRANT ALL PRIVILEGES ON visitor_counter.* TO 'appuser'@'%';
FLUSH PRIVILEGES;
