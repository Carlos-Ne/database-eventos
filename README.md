# database-eventos — modelagem e scripts do Módulo 2 (Eventos)

> **Versão 1.0.0** · Casa São Domingos Sávio · PostgreSQL 18 · Prisma 7.10
>
> A fonte da verdade é o `prisma/schema.prisma` do **backend-eventos**. Este repositório guarda uma cópia dele e os
> scripts SQL puros para quem quer estudar, rodar no DBeaver/pgAdmin ou montar o banco sem a API.

```
database-eventos/
├── sql/01-ddl.sql        cria tipos (enums), tabelas, índices, chaves e CHECKs  (= migration do Prisma)
├── sql/02-dml.sql        carga inicial de desenvolvimento (APAGA e recria os dados do módulo)
├── sql/03-consultas.sql  consultas úteis (arrecadação, situação do evento, vitrine, campanhas...)
├── prisma/schema.prisma  cópia do schema do backend-eventos
└── docker-compose.yaml   PostgreSQL 18 que já sobe com o DDL e o DML aplicados (porta 5433)
```

## Como usar

**Com a API (o normal no dia a dia):** use os comandos do backend — eles aplicam a migration e a carga.

```bash
cd backend-eventos
npm run db:migrate    # = sql/01-ddl.sql
npm run db:seed       # = sql/02-dml.sql
```

**Só o banco, com Docker:**

```bash
docker compose up -d
psql postgresql://postgres:postgres@localhost:5433/db_eventos -f sql/03-consultas.sql
```

**Só o banco, num PostgreSQL já instalado:**

```bash
createdb db_eventos
psql -d db_eventos -v ON_ERROR_STOP=1 -f sql/01-ddl.sql
psql -d db_eventos -v ON_ERROR_STOP=1 -f sql/02-dml.sql
```

Quer depois usar esse banco com a API? Avise o Prisma que a migration já foi aplicada (senão ele acha que o banco
"tem coisa estranha"):

```bash
cd backend-eventos
npx prisma migrate resolve --applied 20261215120000_init_modulo_eventos
npx prisma migrate status      # "Database schema is up to date!"
```

> A carga (`02-dml.sql`) usa datas relativas a `now()`: os eventos de exemplo estão sempre abertos quando você roda.
> As imagens apontam para `/uploads/seed/*.png`, que estão no backend. **A carga pode mudar** conforme a equipe testa.

## Diagrama (ER)

```mermaid
erDiagram
    eventos ||--o{ bazar_itens : "tem"
    eventos ||--o{ apadrinhamento_pedidos : "tem"
    eventos ||--o{ pedidos : "recebe"
    imagens |o--o{ eventos : "capa"
    bazar_itens ||--o{ bazar_item_imagens : "fotos"
    imagens ||--o{ bazar_item_imagens : ""
    apadrinhamento_pedidos ||--o{ apadrinhamento_pedido_imagens : "obras"
    imagens ||--o{ apadrinhamento_pedido_imagens : ""
    apadrinhamento_pedidos ||--o{ apadrinhamento_tags : "tags"
    carrinhos ||--o{ carrinho_itens : "linhas"
    bazar_itens ||--o{ carrinho_itens : ""
    pedidos ||--o{ pedido_itens : "itens (bazar)"
    bazar_itens ||--o{ pedido_itens : ""
    apadrinhamento_pedidos |o--o{ pedidos : "padrinho"
    pedidos |o--o{ email_envios : "e-mails"

    eventos {
        int id PK
        tipo_evento tipo_evento
        varchar nome_evento
        timestamptz data_inicio
        timestamptz data_fim
        status_evento status_evento
        int imagem_capa_id FK
        varchar local_retirada
        varchar instrucoes_retirada
        timestamptz publicado_em
    }
    bazar_itens {
        int id PK
        int evento_id FK
        varchar nome
        int preco "centavos"
        categoria_item categoria
        qualidade_item qualidade
        int quantidade_disponivel
        status_item status
    }
    apadrinhamento_pedidos {
        int id PK
        int evento_id FK
        varchar codigo "AP-001, unico por evento"
        varchar nome_pedido
        jsonb produtos_solicitados
        varchar bilhete
        int valor "centavos"
        status_apadrinhamento status
        varchar codigo_crianca_core "interno"
    }
    pedidos {
        int id PK
        uuid token UK
        tipo_evento tipo_pedido
        int evento_id FK
        int apadrinhamento_pedido_id FK
        varchar nome_completo
        varchar email
        varchar telefone
        varchar cpf
        forma_retirada forma_retirada
        int valor_total "centavos"
        status_pagamento status_pagamento
        gateway_pagamento gateway
        varchar gateway_cobranca_id UK
        timestamptz expira_em
        timestamptz data_pagamento
        timestamptz retirado_em
    }
    pedido_itens {
        int id PK
        int pedido_id FK
        int item_id FK
        varchar nome_item_snapshot
        int quantidade
        int preco_unitario
    }
    carrinhos {
        int id PK
        uuid token UK
    }
    carrinho_itens {
        int id PK
        int carrinho_id FK
        int item_id FK
        int quantidade
        boolean selecionado
    }
    imagens {
        int id PK
        varchar url_imagem
        varchar mime_type
        int tamanho_bytes
    }
    email_envios {
        int id PK
        int pedido_id FK
        tipo_email tipo
        varchar destinatario
        status_email status
        int tentativas
    }
```

## Decisões de modelagem

| Decisão | Por quê |
| ------- | ------- |
| **Enums** no lugar de textos livres (`tipo_evento`, `status_*`, `categoria_item`, `qualidade_item`, `forma_retirada`, `gateway_pagamento`, `tipo_email`) | o banco recusa valores errados ("Bazar", "bazar ", "BAZZAR") |
| **Dinheiro em centavos** (`INTEGER`) | sem erro de arredondamento de `float`; `4990` = R$ 49,90 |
| **`timestamptz`** em todas as datas | o horário é guardado em UTC e exibido no fuso `America/Fortaleza` |
| Situação "agendado/aberto" **não é guardada** | é calculada pela data, então nunca fica desatualizada (ver `03-consultas.sql`, consulta 2) |
| `pedido_itens.preco_unitario` e `nome_item_snapshot` | o pedido guarda o preço e o nome do momento da compra, mesmo que o item mude depois |
| `pedidos.token` e `carrinhos.token` (UUID) | o cliente acessa o próprio pedido/carrinho sem login, sem expor o id sequencial |
| `apadrinhamento_pedidos` sem dados da criança | **LGPD**: só a obra, tags, pedido e bilhete. `codigo_crianca_core` liga ao core e é interno |
| `email_envios` | fila e histórico dos e-mails (reenvio automático e auditoria) |
| `ON DELETE RESTRICT` em pedido → evento/item | ninguém apaga algo que já foi vendido |
| `ON DELETE CASCADE` nas tabelas de ligação (fotos, tags, linhas do carrinho) | elas não fazem sentido sozinhas |

### Restrições `CHECK` (escritas à mão no fim do DDL)

| Tabela | Regra |
| ------ | ----- |
| `eventos` | `data_fim >= data_inicio` |
| `bazar_itens` | `preco > 0`, `quantidade_disponivel >= 0` |
| `apadrinhamento_pedidos` | `valor > 0` |
| `carrinho_itens` | `quantidade > 0` |
| `pedidos` | `valor_total > 0`; `cpf` com 11 dígitos; `telefone` com 10 ou 11 dígitos; pedido de apadrinhamento **tem** `apadrinhamento_pedido_id` e o de bazar **não tem** |
| `pedido_itens` | `quantidade > 0`, `preco_unitario > 0` |

### Únicos e índices principais

- `apadrinhamento_pedidos (evento_id, codigo)` único — `AP-001` não se repete no mesmo evento.
- `carrinho_itens (carrinho_id, item_id)` único — o mesmo item soma a quantidade, não duplica a linha.
- `bazar_item_imagens (item_id, imagem_id)` e `apadrinhamento_pedido_imagens (...)` únicos.
- `pedidos.gateway_cobranca_id` único — o webhook do Asaas acha o pedido certo.
- Índices para as telas: `eventos (status_evento, tipo_evento)`, `bazar_itens (evento_id, status)`,
  `apadrinhamento_pedidos (evento_id, status)`, `apadrinhamento_tags (tag)`, `pedidos (status_pagamento, expira_em)`
  (expiração a cada minuto), `pedidos (evento_id)`, `pedidos (email)`, `email_envios (status, tentativas)`.

## Ciclos de vida (enums de status)

```
Evento:          RASCUNHO ──► PUBLICADO ──► ENCERRADO
                     └──────────┴─────────► CANCELADO
Item do bazar:   DISPONIVEL ◄──► ESGOTADO   (automático pela quantidade)      INATIVO (admin)
Apadrinhamento:  DISPONIVEL ──► RESERVADO ──► APADRINHADO ──► ENTREGUE
                     ▲              │
                     └──(expirou)───┘          DISPONIVEL ──► CANCELADO (admin)
Pagamento:       PENDENTE ──► PAGO ──► ESTORNADO
                     └──► CANCELADO | EXPIRADO
E-mail:          PENDENTE ──► ENVIADO | FALHOU (depois de 3 tentativas)
```

## Dados da carga (`02-dml.sql`)

| Evento | Tipo | Status | Conteúdo |
| ------ | ---- | ------ | -------- |
| 1 · Bazar de Natal 2026 | BAZAR | PUBLICADO (aberto) | 10 itens (1 esgotado, 1 inativo), local e instruções de retirada |
| 2 · Apadrinhamento Volta às Aulas 2027 | APADRINHAMENTO | PUBLICADO (aberto) | AP-001 a AP-005 (AP-003 já apadrinhado), tags e obras |
| 3 · Apadrinhamento de Natal 2026 | APADRINHAMENTO | RASCUNHO | AP-001 |
| 4 · Bazar de Páscoa 2027 | BAZAR | RASCUNHO | vazio (para testar o checklist de publicação) |

Mais 2 pedidos já pagos (um de cada tipo) e 19 imagens. Os CPFs são números de **teste**.
