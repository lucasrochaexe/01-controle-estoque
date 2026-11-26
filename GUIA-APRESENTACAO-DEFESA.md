# Guia de estudo e apresentação — Controle de Estoque com Docker Compose

Este guia acompanha o roteiro da atividade de **Computação em Nuvem | Laboratório Docker** e a configuração deste projeto. O projeto escolhido é `01-controle-estoque`. A aplicação pronta usa Node.js/Express, interface web e PostgreSQL. O foco da atividade é criar e explicar a infraestrutura (`Dockerfile`, `.dockerignore` e `compose.yaml`), não desenvolver um novo sistema.

O roteiro do professor lista cinco aplicações na introdução, mas apresenta seis nomes na lista de projetos. Isso não afeta este trabalho: o projeto desta pasta é `01-controle-estoque`.

## 1. O que o projeto faz

É um CRUD de produtos: permite cadastrar, consultar, atualizar e excluir registros com nome, categoria, quantidade e preço. A interface é servida pela API na porta 3000. O PostgreSQL guarda os produtos.

Fluxo de uma requisição: navegador → API Node/Express → PostgreSQL → API devolve o resultado ao navegador. Os containers se comunicam pela rede Docker `rede-estoque`; o host acessa a interface por `http://localhost:3000`.

## 2. Estrutura dos arquivos

| Arquivo/pasta | Papel |
|---|---|
| `server.js` | Servidor Express, rotas REST, validação dos dados e conexão com PostgreSQL. |
| `public/` | Arquivos da interface web (HTML, CSS e JavaScript). |
| `config.json` | Título, campos e nome da tabela usados pela aplicação/interface. |
| `database/init.sql` | Cria a tabela `produtos` e insere registros iniciais quando o banco é inicializado vazio. |
| `package.json` | Dependências Node e script `npm start`. |
| `Dockerfile` | Receita para construir a imagem própria da API. |
| `compose.yaml` | Define os serviços `app` e `db`, portas, ambiente, rede, volume e verificações. |
| `.dockerignore` | Impede que arquivos desnecessários, como `.env`, PDFs e `node_modules`, entrem no contexto do build. |
| `.env.example` | Modelo de variáveis para referência; no Compose, a senha pode vir de `POSTGRES_PASSWORD`. |

## 3. Docker em palavras simples

- **Imagem**: pacote/modelo que contém o necessário para iniciar um programa.
- **Container**: processo isolado criado a partir de uma imagem.
- **Dockerfile**: receita que ensina a montar uma imagem.
- **Docker Compose**: ferramenta que configura e opera vários containers como uma aplicação.
- **Serviço**: definição de um componente no Compose; aqui, `app` e `db`.
- **Porta**: caminho de acesso ao serviço. `3000:3000` significa porta 3000 do computador ligada à porta 3000 do container.
- **Rede**: permite que containers se encontrem pelo nome do serviço. Por isso o host do banco é `db`, não `localhost`.
- **Volume nomeado**: armazenamento persistente gerenciado pelo Docker. O volume `dados-postgres` mantém o banco mesmo que o container seja removido.
- **Build**: montagem da imagem a partir do Dockerfile.

## 4. Como ler o Dockerfile

```dockerfile
FROM node:20-alpine
WORKDIR /app
COPY package*.json ./
RUN npm install --omit=dev
COPY server.js config.json ./
COPY public ./public
EXPOSE 3000
CMD ["npm", "start"]
```

- `FROM node:20-alpine`: parte da imagem Node.js 20 baseada em Alpine Linux, menor que imagens completas.
- `WORKDIR /app`: define `/app` como diretório de trabalho dentro da imagem; comandos seguintes partem dali.
- `COPY package*.json ./`: copia os manifestos de dependências para `/app`.
- `RUN npm install --omit=dev`: durante a construção da imagem, instala dependências de produção. `RUN` é executado no build.
- `COPY server.js config.json ./` e `COPY public ./public`: adicionam código e interface à imagem.
- `EXPOSE 3000`: documenta que a aplicação usa a porta 3000 no container; sozinho, não publica a porta no computador.
- `CMD ["npm", "start"]`: comando padrão ao iniciar o container. `CMD` executa quando o container inicia, diferentemente de `RUN`.

## 5. Como ler o Compose deste projeto

Em `services`, `app` constrói a imagem local (`build`) e publica `3000:3000`. As variáveis `DB_HOST: db`, `DB_PORT: 5432` e demais `DB_*` dizem à API como chegar ao banco. `depends_on` com `service_healthy` espera o healthcheck do banco passar antes de iniciar a API.

O serviço `db` usa `postgres:16-alpine`. `POSTGRES_DB`, `POSTGRES_USER` e `POSTGRES_PASSWORD` configuram o banco na primeira inicialização. O volume `dados-postgres:/var/lib/postgresql/data` mantém os dados. O bind mount `./database/init.sql:/docker-entrypoint-initdb.d/init.sql:ro` disponibiliza o SQL de inicialização em modo somente leitura (`ro`). Esse SQL só roda automaticamente quando o diretório de dados ainda está vazio.

`networks` cria uma rede `bridge` compartilhada. `volumes` declara o volume nomeado. `restart: unless-stopped` pede ao Docker para reiniciar o serviço após falha/reinício do daemon, a menos que tenha sido parado explicitamente.

## 6. Comandos da apresentação, termo por termo

Execute na pasta que contém `compose.yaml`.

### `docker compose up -d --build`

- `docker`: chama o Docker.
- `compose`: seleciona a ferramenta de orquestração definida pelo Compose.
- `up`: cria e inicia os containers/serviços descritos no YAML, além da rede e do volume necessários.
- `-d`: *detached*; deixa os serviços rodando em segundo plano e devolve o terminal.
- `--build`: constrói/reconstrói a imagem dos serviços que têm `build:` antes de iniciar. Aqui, reconstrói a imagem da API.

### Consultas úteis

- `docker compose ps`: mostra containers deste projeto e seus estados; confirme que `app` e `db` estão ativos e o banco está saudável.
- `docker ps`: mostra todos os containers atualmente em execução no Docker, não apenas este Compose.
- `docker images`: lista imagens disponíveis localmente.
- `docker network ls`: lista redes Docker.
- `docker network inspect NOME_DA_REDE`: detalha uma rede, inclusive containers conectados. Use o nome real exibido por `network ls`; o prefixo do projeto pode variar.
- `docker volume ls`: lista volumes Docker. Procure o volume com sufixo `dados-postgres`.
- `docker compose logs`: exibe logs dos serviços do projeto.
- `docker compose logs -f`: acompanha logs continuamente; `-f` significa *follow*. `Ctrl+C` encerra o acompanhamento, não necessariamente os containers.
- `curl http://localhost:3000/api/health`: faz uma requisição HTTP ao endpoint de saúde; resultado esperado: status `ok` e banco `conectado`.

### Parar, iniciar e persistência

- `docker compose stop`: para os containers, mas os mantém criados.
- `docker compose start`: inicia containers já criados que estavam parados.
- `docker compose down`: para e remove containers e a rede do projeto. Por padrão, preserva volumes nomeados, portanto os dados do PostgreSQL continuam no volume.
- `docker compose up -d`: recria/inicia serviços usando as imagens disponíveis, sem pedir build explicitamente.
- `docker compose up -d --build --force-recreate`: reconstrói as imagens e força a recriação dos containers; o volume nomeado continua existindo.
- **Não use `docker compose down -v` na demonstração de persistência**: `-v` também remove os volumes do Compose e pode apagar o banco salvo.

`docker compose` é a forma atual integrada ao Docker. Em instalações antigas pode existir `docker-compose` (com hífen), com função parecida.

## 7. Roteiro de demonstração (5–8 minutos)

1. Explique que a aplicação já está pronta e que a prática é configurar sua execução com Dockerfile e Compose.
2. Mostre rapidamente o Dockerfile: imagem Node, dependências, arquivos e comando de inicialização.
3. Mostre o `compose.yaml`: dois serviços, API e banco; rede para comunicação; volume para persistência; healthcheck para prontidão.
4. Execute `docker compose up -d --build` e explique cada parte do comando.
5. Execute `docker compose ps` e `docker compose logs` para provar que os serviços iniciaram.
6. Abra `http://localhost:3000` e cadastre um produto de demonstração.
7. Atualize a quantidade (simule uma venda) e exclua outro produto. Se preferir demonstrar todas as operações, cadastre um produto descartável para excluir.
8. Mostre `http://localhost:3000/api/health` ou execute `curl http://localhost:3000/api/health`.
9. Execute `docker compose down` e depois `docker compose up -d`; atualize a página e mostre que o produto cadastrado continua lá. Explique que os containers foram removidos, mas o volume do banco permaneceu.

Essa ordem cobre os objetivos avaliados no roteiro: imagem personalizada, serviços Compose, conexão Node/PostgreSQL, rede, volume, SQL inicial, verificação/diagnóstico e explicação da infraestrutura.

## 8. Fala inicial sugerida

> “Este projeto é um controle de estoque com interface web e operações de cadastro, consulta, atualização e exclusão. A aplicação roda em um container Node.js e o PostgreSQL em outro. O Compose conecta os serviços numa rede compartilhada; a API encontra o banco pelo nome `db`. A porta web é publicada no meu computador e os dados do PostgreSQL ficam num volume nomeado, separado do ciclo de vida dos containers. Vou demonstrar a inicialização, as operações e a persistência dos dados.”

## 9. Perguntas prováveis do professor

**Por que existem dois containers?**  Cada serviço tem função própria: a API executa a lógica e o PostgreSQL armazena dados. Isso permite configurar e reiniciar cada componente separadamente.

**Por que `DB_HOST` é `db` e não `localhost`?**  Dentro do container da API, `localhost` aponta para o próprio container da API. Na rede Compose, o nome do serviço PostgreSQL (`db`) funciona como endereço DNS.

**O que significa `3000:3000`?**  A porta 3000 do host é encaminhada para a porta 3000 dentro do container da API. O primeiro número é do host; o segundo, do container.

**Para que serve o volume?**  Os dados do banco ficam fora da camada descartável do container. Assim, remover e recriar containers não apaga os registros.

**O `init.sql` roda sempre?**  Não. A imagem oficial executa scripts de inicialização quando o diretório de dados do PostgreSQL está vazio. Se o volume já contém um banco, o script não é reaplicado.

**Qual a diferença entre `stop`, `down` e `down -v`?**  `stop` só para; `down` remove containers e rede, preservando por padrão volumes nomeados; `down -v` também remove volumes e pode apagar os dados.

**O que o healthcheck verifica?**  O comando `pg_isready` verifica se o PostgreSQL aceita conexões. `depends_on` com `service_healthy` evita iniciar a API antes de o banco ficar pronto.

**O que `EXPOSE 3000` faz?**  Registra/documenta a porta usada pela aplicação na imagem. A publicação para o host é feita no Compose por `ports`.

**O que acontece se a API for recriada?**  O container da API pode ser substituído; o banco e seu volume são serviços separados. A persistência depende de manter o volume.

**Por que não publicar a porta do PostgreSQL no host?**  A API acessa o banco pela rede interna do Compose. Para esta demonstração, só a interface precisa estar acessível pelo computador.

## 10. Cuidados e solução rápida de problemas

- Se a porta 3000 já estiver ocupada, o mapeamento pode falhar. Verifique os logs/containers e libere a porta antes de iniciar.
- Se o banco não ficar saudável, veja `docker compose logs db` e confira configuração e disponibilidade de recursos.
- Se não aparecerem os registros de exemplo, o volume pode já ter sido inicializado. O `init.sql` não reexecuta em banco existente.
- O Compose usa `POSTGRES_PASSWORD` se definida; caso contrário, este YAML tem a senha didática de fallback `estoque_senha_local`. É adequada apenas ao laboratório, não a produção.
- O teste de persistência precisa ser feito com `down` sem `-v`.
- A avaliação descrita na prática é uma demonstração presencial: mantenha os arquivos no ambiente e mostre a aplicação funcionando.

## 11. Como defender o escopo do trabalho

Se perguntarem o que foi desenvolvido, explique com precisão: “O sistema e sua interface foram fornecidos. Minha parte foi preparar a infraestrutura de containerização: imagem da aplicação, exclusão de arquivos desnecessários do contexto, serviços do Compose, rede, volume, variáveis, inicialização do banco e verificação de funcionamento.”

Se perguntarem como você validou, mostre evidências ao vivo: `docker compose ps` para estado, `docker compose logs` para inicialização, navegador para CRUD, endpoint `/api/health` para conexão com o PostgreSQL e o ciclo `down`/`up` para persistência.

## 12. Cola rápida

```text
Subir e construir:  docker compose up -d --build
Ver estado:         docker compose ps
Ver logs:           docker compose logs
Testar API:         curl http://localhost:3000/api/health
Abrir sistema:      http://localhost:3000
Parar/remover:      docker compose down
Subir novamente:    docker compose up -d
Persistência:       down sem -v preserva o volume nomeado
```
