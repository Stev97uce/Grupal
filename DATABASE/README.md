# MySQL Database - Visitor Counter

## Descripción
Base de datos MySQL dockerizada para almacenar el contador de visitas.

## Estructura

- `Dockerfile`: Imagen personalizada de MySQL 8.0
- `init.sql`: Script de inicialización de base de datos
- `docker-compose.yml`: Orquestación del contenedor MySQL

## Uso Local

```bash
# Construir y levantar
docker-compose up -d

# Ver logs
docker-compose logs -f

# Conectar a MySQL
docker exec -it visitor-database mysql -u appuser -papppassword visitor_counter

# Detener
docker-compose down

# Detener y eliminar volumen (CUIDADO: borra datos)
docker-compose down -v
```

## Configuración

**Variables de entorno:**
- `MYSQL_ROOT_PASSWORD`: rootpassword
- `MYSQL_DATABASE`: visitor_counter
- `MYSQL_USER`: appuser
- `MYSQL_PASSWORD`: apppassword

**Puerto:** 3306

## Tablas

### visitors
- `id`: Primary key
- `count`: Contador de visitas
- `updated_at`: Última actualización
- `created_at`: Fecha de creación

### visitor_logs
- `id`: Primary key
- `action`: Tipo de acción (increment, reset)
- `previous_count`: Contador anterior
- `new_count`: Contador nuevo
- `ip_address`: IP del cliente
- `user_agent`: User agent del navegador
- `created_at`: Timestamp
