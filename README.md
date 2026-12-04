# 🗄️ Database - Módulo de Eventos (Casa São Domingos Sávio)

Repositório responsável pela modelagem relacional, scripts de criação de tabelas, restrições de integridade e carga inicial de dados (seed) do módulo de eventos do sistema **Casa São Domingos Sávio**.

## 🛠️ Tecnologias Utilizadas
* **SGBD:** PostgreSQL (compatível com SQL padrão)
* **Ambiente / Containerização:** Docker & Docker Compose (opcional)
* **Ferramentas de Apoio:** DBeaver / pgAdmin

## 📁 Estrutura do Repositório
```text
database-eventos/
├── sql/
│   ├── 01_create_tables.sql   # Criação das tabelas, chaves (PK/FK) e restrições
│   └── 02_seed.sql            # Dados iniciais para testes e desenvolvimento
├── docker-compose.yml         # Configuração do container do banco de dados
└── README.md

🧩 Modelagem e Regras de Integridade
O banco de dados foi projetado para garantir consistência referencial e validação na camada de dados:

Chaves Primárias (PRIMARY KEY) e Estrangeiras (FOREIGN KEY) com políticas explícitas (ON DELETE RESTRICT / ON DELETE CASCADE e ON UPDATE CASCADE).

Restrições de Domínio e Unicidade: NOT NULL, UNIQUE (ex.: e-mails únicos e prevenção de inscrições duplicadas no mesmo evento) e CHECK (validação de datas, capacidade máxima e status permitidos).

🚀 Como Executar
Clone o repositório:
git clone [https://github.com/Carlos-Ne/database-eventos.git](https://github.com/Carlos-Ne/database-eventos.git)
cd database-eventos

Suba a instância do banco de dados (via Docker ou instalação local):
docker-compose up -d

Equipe
Carlos Neto
Jacó
Samuel
