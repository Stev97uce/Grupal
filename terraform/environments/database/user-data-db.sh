#!/bin/bash
set -e

# Update system
sudo dnf update -y

# Install Docker
sudo dnf install -y docker
sudo systemctl start docker
sudo systemctl enable docker
sudo usermod -aG docker ec2-user

# Install Docker Compose
sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose

# Wait for EBS volume to be attached
sleep 30

# Format and mount EBS volume if not already formatted
if ! sudo file -s /dev/nvme1n1 | grep -q "ext4"; then
    sudo mkfs -t ext4 /dev/nvme1n1
fi

# Create mount point
sudo mkdir -p /var/lib/mysql-data

# Mount the volume
sudo mount /dev/nvme1n1 /var/lib/mysql-data

# Add to fstab for auto-mount on reboot
echo "/dev/nvme1n1 /var/lib/mysql-data ext4 defaults,nofail 0 2" | sudo tee -a /etc/fstab

# Set permissions
sudo chown -R 999:999 /var/lib/mysql-data

# Create database directory
mkdir -p /home/ec2-user/database
cd /home/ec2-user/database

# Create init.sql
cat > init.sql <<'EOSQL'
CREATE DATABASE IF NOT EXISTS visitor_counter;
USE visitor_counter;

CREATE TABLE IF NOT EXISTS visitors (
    id INT AUTO_INCREMENT PRIMARY KEY,
    count INT NOT NULL DEFAULT 0,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO visitors (count) VALUES (0) ON DUPLICATE KEY UPDATE count=count;

CREATE TABLE IF NOT EXISTS visitor_logs (
    id INT AUTO_INCREMENT PRIMARY KEY,
    action VARCHAR(50) NOT NULL,
    previous_count INT,
    new_count INT,
    ip_address VARCHAR(45),
    user_agent TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_created_at ON visitor_logs(created_at);
CREATE INDEX idx_action ON visitor_logs(action);

GRANT ALL PRIVILEGES ON visitor_counter.* TO 'appuser'@'%';
FLUSH PRIVILEGES;
EOSQL

# Create docker-compose.yml
cat > docker-compose.yml <<EOF
version: '3.8'

services:
  mysql:
    image: mysql:8.0
    container_name: visitor-database
    environment:
      MYSQL_ROOT_PASSWORD: ${db_root_password}
      MYSQL_DATABASE: visitor_counter
      MYSQL_USER: appuser
      MYSQL_PASSWORD: ${db_password}
    ports:
      - "3306:3306"
    volumes:
      - /var/lib/mysql-data:/var/lib/mysql
      - ./init.sql:/docker-entrypoint-initdb.d/init.sql
    restart: unless-stopped
    command: --bind-address=0.0.0.0
    healthcheck:
      test: ["CMD", "mysqladmin", "ping", "-h", "localhost", "-u", "root", "-p${db_root_password}"]
      interval: 30s
      timeout: 10s
      retries: 5
      start_period: 30s

networks:
  default:
    driver: bridge
EOF

# Change ownership
sudo chown -R ec2-user:ec2-user /home/ec2-user/database

# Start MySQL container
sudo /usr/local/bin/docker-compose up -d

# Create backup script
cat > /home/ec2-user/backup_mysql.sh <<'EOF'
#!/bin/bash
BACKUP_DIR="/var/lib/mysql-data/backups"
mkdir -p $BACKUP_DIR
DATE=$(date +%Y%m%d_%H%M%S)
sudo docker exec visitor-database mysqldump -u root -p${db_root_password} --all-databases > $BACKUP_DIR/backup_$DATE.sql
# Keep only last 7 days of backups
find $BACKUP_DIR -name "backup_*.sql" -mtime +7 -delete
EOF

chmod +x /home/ec2-user/backup_mysql.sh
echo "0 2 * * * /home/ec2-user/backup_mysql.sh" | sudo crontab -

# Log completion
echo "Database setup completed at $(date)" > /home/ec2-user/setup.log
echo "MySQL is running on port 3306" >> /home/ec2-user/setup.log
