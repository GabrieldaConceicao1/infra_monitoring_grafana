---
sidebar_label: 'Grafana'
---

## 📌 Grafana Na Ec2 e RDS

Este projeto implementa o **Grafana com PostgreSQL** utilizando **Docker Compose**, rodando em uma instância **EC2 t3.small**, na região **us-east-1**, dentro de **subnet privada** da conta **ConcretoFIDC (442042519393)**.

A solução separa claramente:
- **Infraestrutura** (Terraform)
- **Configuração** (Grafana, Prometheus, CloudWatch)
- **Dados persistentes** (Volumes Docker)


---

## 🏗 Arquitetura

- **EC2**: t3.small
- **Sistema operacional**: Amazon Linux
- **Containers**:
  - `grafana/grafana:10.2.3` (imagem oficial)
  - `postgres:15`
- **Orquestração**: Docker Compose
- **Rede**: bridge (Docker)
- **Persistência**: volumes Docker nomeados

---

## 📂 Estrutura de Diretórios

### Host (EC2)

**/etc/grafana**
- grafana.ini
-  provisioning
   - /datasources
   - /dashboards

**docker-compose**
  - docker-compose.yml
- .env     

## 🗄 Persistência de Dados

A persistência é feita usando **volumes Docker nomeados**, conforme padrão oficial:

| Serviço     | Path no Container              | Volume             | Tipo        |
|-------------|-------------------------------|--------------------|--------------|
| Grafana     | `/var/lib/grafana`            | `grafana-data`     | Dados        |
| Grafana     | `/etc/grafana`                | bind mount (host)  | Configuração |
| PostgreSQL  | `/var/lib/postgresql/data`    | `postgres-data`    | Banco        |

### Justificativa
- `/etc` → **configuração**
- `/var/lib` → **dados mutáveis**

"Isso segue o **Filesystem Hierarchy Standard (FHS)** e as recomendações oficiais das imagens Docker."

---

### ⚠️ Backup
```bash
# Backup do PostgreSQL
docker exec grafana-postgres pg_dump -U grafana grafana > backup_$(date +%Y%m%d).sql

# Backup dos volumes
docker run --rm -v grafana-data:/data -v $(pwd):/backup alpine tar czf /backup/grafana-data-backup.tar.gz /data
```

### 🔄 Restore
```bash
# Restore do PostgreSQL
cat backup.sql | docker exec -i grafana-postgres psql -U grafana -d grafana

# Restore do volume
docker run --rm -v grafana-data:/data -v $(pwd):/backup alpine tar xzf /backup/grafana-data-backup.tar.gz -C /
```

---

## ⚙️ Variáveis de Ambiente (.env)

```env
POSTGRES_DB=grafana
POSTGRES_USER=grafana
POSTGRES_PASSWORD=********

GF_DATABASE_TYPE=postgres
GF_DATABASE_HOST=grafana-postgres:5432
GF_DATABASE_NAME=grafana
GF_DATABASE_USER=grafana
GF_DATABASE_PASSWORD=********

```

## 🐳 Docker Compose

O Docker Compose é responsável por: Subir os serviços, Gerenciar dependências, Facilitar upgrades e Garantir persistência.


- Subir o ambiente
```env 
docker compose --env-file .env up -d
```

## Validação da Persistência
- Grafana:
```env 
docker exec -it grafana ls /var/lib/grafana
```

- PostgreSQL:
```env 
docker exec -it grafana-postgres ls /var/lib/postgresql/data
```

- Volumes:
```env
docker volume ls
docker volume inspect docker-compose_grafana-data
docker volume inspect docker-compose_postgres-data
```
## Integração com Prometheus para EC2
- Datasource Prometheus configurado no provisioning
- Prometheus único para múltiplas contas AWS
- Dashboards reutilizáveis via variáveis

---

## Service Discovery AWS
- Contas:
  - Admin
  - Dev
  - Stg
  - Prod
- Filtro: instâncias EC2 em estado `running`
- Metadados via tags AWS

---


## Padronização de Labels
| Label | Descrição |
|-----|-----------|
| job | Origem da coleta |
| nodename | Função da instância |
| instance | IP:PORT (técnico) |


**Decisão crítica:**  
Nunca sobrescrever `instance`.

---

## Grafana — Variáveis
- job
- nodename
- instance


Boas práticas:
- Variáveis não se auto-referenciam
- Uso da métrica `up`
- Filtro por job selecionado

---

## Comportamento Esperado
- Jobs antigos podem aparecer devido ao TSDB
- Remoção automática após período de retenção
- Comportamento normal do Prometheus

---

## Decisões de Arquitetura
- Prometheus centralizado
- Dashboard único e parametrizado
- Labels padronizados
- Separação clara entre coleta, visualização e persistência

---

## 📊Cloudwatch - Banco de Dados
- CloudWatch como fonte de métricas
- Grafana como visualização
- IAM Role para autenticação

---

## 🏗 Arquitetura

**AWS Account**
 * EC2 (Grafana)
 * IAM Role (CloudWatchReadOnly)

--- 

## 🔐 Autenticação 

**No Grafana**

- Configuration - Data Sources
- Adicionar CloudWatch
- Authentication - Access e Secret Key
- Region - us-east-1

---
