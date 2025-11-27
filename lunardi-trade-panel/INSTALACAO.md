# Instruções de Instalação - Lunardi Trade Panel

## 1. Configurar Banco de Dados SQLite

Edite o arquivo `.env` no diretório `lunardi-trade-panel`:

```env
DB_CONNECTION=sqlite
DB_DATABASE=C:/lunardi-trade/lunardi_trade.sqlite
```

**IMPORTANTE:** O caminho deve ser o mesmo usado no EA MQL5.

## 2. Criar Diretório e Banco de Dados

Crie o diretório e o arquivo de banco (se não existir):

```bash
mkdir C:\lunardi-trade
touch C:\lunardi-trade\lunardi_trade.sqlite
```

No Windows PowerShell:
```powershell
New-Item -ItemType Directory -Force -Path "C:\lunardi-trade"
New-Item -ItemType File -Force -Path "C:\lunardi-trade\lunardi_trade.sqlite"
```

## 3. Executar Migrations

```bash
cd lunardi-trade-panel
php artisan migrate
```

## 4. Criar Usuário Admin

Execute o seeder para criar automaticamente o usuário admin:

```bash
php artisan db:seed
```

Isso criará um usuário admin com:
- **Email:** `admin@admin.com`
- **Senha:** `123456`

> **Nota:** O seeder usa `updateOrCreate`, então você pode executá-lo múltiplas vezes sem criar duplicados.

**Alterar senha após primeiro login:**
- Acesse o painel e vá em Profile (menu superior direito)
- Altere a senha na seção de configurações

## 5. Iniciar Servidor

```bash
php artisan serve
```

Acesse: `http://localhost:8000`

## 6. Configuração do EA MQL5

No MetaTrader 5, configure o input do EA:

```
SqliteDbPath = "C:\\lunardi-trade\\lunardi_trade.sqlite"
```

**Nota sobre Integração SQLite:**

A implementação atual usa **SQLite real** através de DLL. O EA acessa diretamente o banco SQLite compartilhado com o Laravel.

**IMPORTANTE:** O EA requer a DLL SQLite3 instalada. Consulte o README.md principal para instruções completas de instalação da DLL.

## Estrutura de Arquivos Compartilhados

- **Banco SQLite:** `C:\lunardi-trade\lunardi_trade.sqlite` (compartilhado entre EA e Laravel)
  - O EA cria e atualiza as tabelas automaticamente
  - O Laravel lê e escreve no mesmo banco
  - Não há fallback CSV, JSON ou TXT - apenas SQLite real

