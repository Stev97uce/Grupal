# 🚀 Visitor Counter - Aplicación Full Stack Multi-Ambiente con MySQL

## 📋 Descripción

Aplicación web full stack de contador de visitas con arquitectura multi-ambiente (QA y Producción), completamente dockerizada y con base de datos MySQL persistente.

### Características Principales:
- **Backend**: Node.js + Express + MySQL
- **Frontend**: HTML + CSS + JavaScript + Nginx
- **Base de Datos**: MySQL 8.0 dockerizada con volumen persistente
- **Containerización**: Docker & Docker Compose
- **CI/CD**: GitHub Actions con workflows separados para QA y Producción
- **Infraestructura AWS**: 
  - 2 VPCs aisladas (QA y Producción)
  - 2 EC2 por ambiente (4 total para aplicaciones)
  - 1 EC2 dedicada para MySQL (compartida pero aislada)
  - 2 Load Balancers (uno por ambiente)
  - 5 instancias EC2 en total

---

## 🏗️ Arquitectura de la Solución

```
                         INTERNET
                            │
                            │
            ┌───────────────┴───────────────┐
            │                               │
            ▼                               ▼
    ┌──────────────┐              ┌──────────────┐
    │   QA ALB     │              │  PROD ALB    │
    │  (10.1.x.x)  │              │  (10.2.x.x)  │
    └──────┬───────┘              └──────┬───────┘
           │                              │
    ┌──────┴───────┐              ┌──────┴───────┐
    │   QA VPC     │              │  PROD VPC    │
    │ 10.1.0.0/16  │              │ 10.2.0.0/16  │
    └──────┬───────┘              └──────┬───────┘
           │                              │
    ┌──────┴────────┐              ┌─────┴────────┐
    │  2 x EC2 QA   │              │ 2 x EC2 PROD │
    │  (App Only)   │              │  (App Only)  │
    └───────────────┘              └──────────────┘
           │                              │
           │         ┌────────────┐       │
           └────────►│  DB VPC    │◄──────┘
                     │10.3.0.0/16 │
                     │            │
                     │  MySQL EC2 │
                     │ (Isolated) │
                     └────────────┘
```

### Componentes de Infraestructura:

**VPC QA (10.1.0.0/16)**
- 2 Subnets públicas en diferentes AZs
- 2 Instancias EC2 t3.micro
- 1 Application Load Balancer
- Security Groups aislados

**VPC Producción (10.2.0.0/16)**
- 2 Subnets públicas en diferentes AZs
- 2 Instancias EC2 t3.micro
- 1 Application Load Balancer
- Security Groups aislados

**VPC Database (10.3.0.0/16)**
- 1 Subnet pública
- 1 Instancia EC2 t3.small con MySQL dockerizado
- Volumen EBS de 20GB persistente
- Acceso controlado desde QA y Producción

---

## 📁 Estructura del Proyecto

```
.
├── BACKEND/                        # Backend API
│   ├── server.js                   # Servidor con conexión MySQL
│   ├── server.test.js              # Tests unitarios
│   ├── package.json
│   ├── Dockerfile
│   ├── docker-compose.yml
│   ├── .env.example
│   ├── .env.qa
│   └── .env.production
│
├── FRONTEND/                       # Frontend web
│   ├── public/index.html           # Interfaz web
│   ├── nginx.conf                  # Reverse proxy
│   ├── Dockerfile
│   └── docker-compose.yml
│
├── DATABASE/                       # Base de datos MySQL
│   ├── Dockerfile
│   ├── init.sql                    # Schema e inicialización
│   ├── docker-compose.yml
│   └── README.md
│
├── terraform/                      # Infraestructura como código
│   ├── modules/                    # Módulos reutilizables
│   │   ├── vpc/
│   │   ├── security_groups/
│   │   └── alb/
│   │
│   └── environments/               # Configuraciones por ambiente
│       ├── qa/                     # Ambiente QA
│       │   ├── main.tf
│       │   ├── variables.tf
│       │   ├── outputs.tf
│       │   └── user-data-app.sh
│       │
│       ├── production/             # Ambiente Producción
│       │   ├── main.tf
│       │   ├── variables.tf
│       │   ├── outputs.tf
│       │   └── user-data-app.sh
│       │
│       └── database/               # Base de datos
│           ├── main.tf
│           ├── variables.tf
│           ├── outputs.tf
│           └── user-data-db.sh
│
└── .github/workflows/              # CI/CD Pipelines
    ├── backend.yml                 # Pipeline backend (QA y Prod)
    └── frontend.yml                # Pipeline frontend (QA y Prod)
```

---

## 🔧 Requisitos

- Git
- Docker Desktop
- Node.js v18+
- Terraform v1.0+
- AWS CLI configurado
- Cuenta GitHub
- Cuenta DockerHub
- Cuenta AWS

---

## 🚀 Guía de Despliegue

### PASO 1: Configurar Repositorio y Branches

```bash
# Clonar repositorio
git clone https://github.com/Stev97uce/Grupal.git
cd Grupal

# Crear branch QA
git checkout -b qa
git push -u origin qa

# Volver a main (producción)
git checkout main
```

### PASO 2: Configurar GitHub

#### 2.1 Crear Secretos

Ir a `Settings → Secrets → Actions` y crear:

```
DOCKERHUB_USERNAME: stevxd97
DOCKERHUB_TOKEN: [tu token]
```

#### 2.2 Configurar Ambiente de Producción

Ir a `Settings → Environments → New environment`

Nombre: `production`

Configurar:
- ✅ Required reviewers (agregar tu usuario)
- ✅ Wait timer: 0 minutos

### PASO 3: Desplegar Base de Datos

```bash
# Crear key pair primero
aws ec2 create-key-pair --key-name visitor-counter-key --query 'KeyMaterial' --output text > visitor-counter-key.pem

# Navegar a directorio de database
cd terraform/environments/database

# Inicializar Terraform
terraform init

# Crear archivo de variables
cat > terraform.tfvars <<EOF
aws_region        = "us-east-1"
project_name      = "visitor-counter"
db_instance_type  = "t3.small"
db_volume_size    = 20
key_name          = "visitor-counter-key"
db_root_password  = "CHANGE_ME_ROOT_PASSWORD"
db_password       = "CHANGE_ME_APP_PASSWORD"
allowed_ssh_cidrs = ["YOUR_IP/32"]
EOF

# Aplicar
terraform apply

# Guardar la IP privada de la base de datos
terraform output database_private_ip
# Ejemplo: 10.3.1.50
```

### PASO 4: Desplegar Ambiente QA

```bash
cd ../qa

# Inicializar
terraform init

# Crear variables (usar la IP de la base de datos del paso anterior)
cat > terraform.tfvars <<EOF
aws_region        = "us-east-1"
project_name      = "visitor-counter"
instance_type     = "t3.micro"
key_name          = "visitor-counter-key"
dockerhub_username = "stevxd97"
db_host           = "10.3.1.50"  # IP de la base de datos
db_password       = "SAME_AS_STEP_3"
allowed_ssh_cidrs = ["YOUR_IP/32"]
EOF

# Aplicar
terraform apply

# Obtener URL de QA
terraform output alb_url
```

### PASO 5: Desplegar Ambiente Producción

```bash
cd ../production

# Inicializar
terraform init

# Crear variables
cat > terraform.tfvars <<EOF
aws_region        = "us-east-1"
project_name      = "visitor-counter"
instance_type     = "t3.micro"
key_name          = "visitor-counter-key"
dockerhub_username = "stevxd97"
db_host           = "10.3.1.50"  # Misma IP de base de datos
db_password       = "SAME_AS_STEP_3"
allowed_ssh_cidrs = ["YOUR_IP/32"]
EOF

# Aplicar
terraform apply

# Obtener URL de Producción
terraform output alb_url
```

### PASO 6: Flujo de Trabajo GitFlow

#### Desarrollo en QA:

```bash
# Trabajar en branch qa
git checkout qa

# Hacer cambios
# ... editar archivos ...

# Commit y push
git add .
git commit -m "feat: nueva funcionalidad"
git push origin qa

# GitHub Actions desplegará automáticamente a QA
```

#### Promoción a Producción:

```bash
# Crear Pull Request de qa → main
# En GitHub: Pull Requests → New Pull Request
# Base: main ← Compare: qa

# Describir cambios
# Solicitar review

# Una vez aprobado el PR y merged:
# GitHub Actions solicitará aprobación manual para desplegar a producción

# Aprobar en: GitHub → Actions → [Workflow] → Review deployments
```

---

## 🔍 Endpoints API

```bash
GET  /health                    # Health check (muestra ambiente)
GET  /api/visitors              # Obtener contador
POST /api/visitors/increment    # Incrementar contador
POST /api/visitors/reset        # Reiniciar contador
GET  /api/visitors/logs         # Ver logs de visitas
```

---

## 🧪 Pruebas Locales

### Backend con MySQL:

```bash
cd BACKEND

# Levantar backend + database
docker-compose up -d

# Ver logs
docker-compose logs -f

# Probar endpoints
curl http://localhost:3000/health
curl http://localhost:3000/api/visitors
curl -X POST http://localhost:3000/api/visitors/increment

# Detener
docker-compose down
```

### Full Stack:

```bash
cd FRONTEND

# Levantar frontend + backend + database
docker-compose up -d

# Abrir: http://localhost

# Detener
docker-compose down
```

---

## 🔒 Seguridad

### Aislamiento de Ambientes:
- QA y Producción en VPCs separadas
- Sin conectividad entre VPCs de aplicación
- Database en VPC aislada con acceso controlado

### Security Groups:
- ALB: Solo 80/443 desde internet
- App EC2: Solo 80 desde ALB, SSH restringido
- Database EC2: Solo 3306 desde VPCs de app

### Credenciales:
- Usar AWS Secrets Manager en producción
- Rotar passwords regularmente
- No commitear archivos `.env`

---

## 📊 Costos AWS Estimados

**Por Mes (us-east-1):**
- 4 EC2 t3.micro (apps): ~$30
- 1 EC2 t3.small (DB): ~$15
- 2 ALB: ~$32
- EBS 20GB: ~$2
- Data Transfer: ~$5
- **Total: ~$84/mes**

⚠️ **Ejecutar `terraform destroy` en cada ambiente cuando no se use**

---

## 🧹 Limpieza de Recursos

```bash
# Destruir Producción
cd terraform/environments/production
terraform destroy

# Destruir QA
cd ../qa
terraform destroy

# Destruir Database (ÚLTIMO - perderás los datos)
cd ../database
terraform destroy
```

---

## 📝 Configurar Subdominio en Cloudflare

Una vez desplegado, solicita al ingeniero los subdominios:
- `qa.tudominio.com` → apuntar a QA ALB DNS
- `prod.tudominio.com` → apuntar a Production ALB DNS

En Cloudflare:
1. DNS → Add Record
2. Type: CNAME
3. Name: qa (o prod)
4. Target: [ALB DNS Name]
5. Proxy status: DNS only

---

## 👨‍💻 Autor

**Stev97uce**
- GitHub: [@Stev97uce](https://github.com/Stev97uce)
- DockerHub: [stevxd97](https://hub.docker.com/u/stevxd97)
- Repositorio: [Grupal](https://github.com/Stev97uce/Grupal)

---

## 📄 Licencia

Proyecto académico - Sistemas Distribuidos

