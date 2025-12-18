# 🚀 Contador de Visitas - Full Stack con Docker y AWS

## 📋 Descripción

Aplicación web full stack de contador de visitas con:
- **Backend**: Node.js + Express (API REST)
- **Frontend**: HTML + CSS + JavaScript + Nginx
- **Containerización**: Docker & Docker Compose
- **CI/CD**: GitHub Actions
- **Infraestructura AWS**: ALB + Auto Scaling + EC2

---

## 📁 Estructura del Proyecto

```
.
├── BACKEND/                    # Backend API
│   ├── server.js              # Servidor Express
│   ├── server.test.js         # Tests unitarios
│   ├── package.json
│   ├── Dockerfile
│   └── docker-compose.yml
│
├── FRONTEND/                   # Frontend web
│   ├── public/index.html      # Interfaz web
│   ├── nginx.conf             # Configuración Nginx
│   ├── Dockerfile
│   └── docker-compose.yml
│
├── terraform/                  # Infraestructura AWS
│   ├── main.tf
│   ├── vpc.tf
│   ├── load_balancer.tf
│   ├── autoscaling.tf
│   ├── security_groups.tf
│   └── user-data.sh
│
└── .github/workflows/          # CI/CD
    ├── backend.yml
    └── frontend.yml
```

---

## 🎯 Arquitectura de la Solución

```
┌─────────────┐
│   Usuario   │
└──────┬──────┘
       │ HTTP
       ▼
┌──────────────────────────┐
│  Application Load        │
│  Balancer (ALB)          │
└──────┬───────────────────┘
       │
       ├─────────┬─────────┬─────────┐
       ▼         ▼         ▼         ▼
    ┌────┐   ┌────┐   ┌────┐   ┌────┐
    │EC2 │   │EC2 │   │EC2 │   │EC2 │  Auto Scaling Group
    │t3  │   │t3  │   │t3  │   │t3  │  (3-4 instancias)
    └─┬──┘   └─┬──┘   └─┬──┘   └─┬──┘
      │        │        │        │
      └────────┴────────┴────────┘
               │
        ┌──────▼──────────┐
        │  Docker Compose │
        │  ┌────────────┐ │
        │  │ Frontend   │ │  Nginx :80
        │  │ Container  │ │
        │  └──────┬─────┘ │
        │         │        │
        │  ┌──────▼─────┐ │
        │  │  Backend   │ │  Node.js :3000
        │  │  Container │ │
        │  └────────────┘ │
        └─────────────────┘
```

---

## 🔧 Requisitos

- Git
- Docker Desktop
- Node.js v18+
- Terraform v1.0+
- Cuenta GitHub y DockerHub
- Cuenta AWS con credenciales

---

## 🚀 Guía Rápida

### 1. Desarrollo Local

```bash
# Clonar repositorio
git clone https://github.com/Stev97uce/Evaluacion.git
cd Evaluacion

# Probar backend
cd BACKEND
npm install
npm test
npm start

# Probar con Docker
cd ../FRONTEND
docker-compose up -d
# Abrir: http://localhost

docker-compose down
```

### 2. Configurar GitHub Actions

1. Ve a: `Settings → Secrets → Actions`
2. Crear secretos:
   - `DOCKERHUB_USERNAME`: stevxd97
   - `DOCKERHUB_TOKEN`: [tu token]

```bash
# Push a GitHub
git add .
git commit -m "Initial commit"
git push origin main
```

### 3. Desplegar en AWS

```bash
# Configurar AWS CLI
aws configure

# Crear key pair
aws ec2 create-key-pair --key-name visitor-counter-key --query 'KeyMaterial' --output text > visitor-counter-key.pem

# Desplegar infraestructura
cd terraform
terraform init
terraform apply
# Escribir: yes

# Obtener URL
terraform output load_balancer_url
# Esperar 5 minutos para inicialización
```

### 4. Limpiar Recursos

```bash
cd terraform
terraform destroy
# Escribir: yes
```

---

## 🧪 Endpoints API

```bash
GET  /health                    # Health check
GET  /api/visitors              # Obtener contador
POST /api/visitors/increment    # Incrementar
POST /api/visitors/reset        # Reiniciar
```

---

## 🔍 Troubleshooting

**GitHub Actions falla:**
- Verificar secretos DOCKERHUB_USERNAME y DOCKERHUB_TOKEN

**Load Balancer 502/503:**
- Esperar 5 minutos para inicialización de instancias

**Verificar logs en EC2:**
```bash
ssh -i visitor-counter-key.pem ec2-user@[EC2_IP]
sudo docker-compose logs
```

---

## 💰 Costos AWS

- 3 × EC2 t3.micro: ~$22.50/mes
- ALB: ~$16/mes
- **Total**: ~$38/mes

⚠️ **Ejecutar `terraform destroy` después de pruebas**

---

## 👨‍💻 Autor

**Stev97uce**
- GitHub: [@Stev97uce](https://github.com/Stev97uce)
- DockerHub: [stevxd97](https://hub.docker.com/u/stevxd97)

---

## 📄 Licencia

Proyecto académico - Sistemas Distribuidos

