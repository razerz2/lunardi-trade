# Changelog - Implementação SQLite Real

## [1.1.0] - 2025-11-27

### ✅ Adicionado

- **SQLiteWrapper.mqh**: Novo módulo wrapper completo para acesso à DLL SQLite3
  - Suporte completo a prepared statements
  - Bind de parâmetros (text, double, int64, null)
  - Leitura de colunas
  - Tratamento de erros

### 🔄 Modificado

- **DatabaseLogger.mqh**: Reescrito completamente
  - ❌ Removido: Sistema de CSV/JSON/TXT
  - ✅ Adicionado: Acesso direto ao SQLite via DLL
  - ✅ Trades gravados diretamente na tabela `trades`
  - ✅ Logs gravados diretamente na tabela `log_entries`
  - ✅ Criação automática de tabelas e índices

- **ControlFlags.mqh**: Reescrito completamente
  - ❌ Removido: Arquivo `.control` texto
  - ✅ Adicionado: Acesso direto ao SQLite via DLL
  - ✅ Leitura direta de `control_flags.trading_status`
  - ✅ Escrita direta em `control_flags.trading_status`
  - ✅ Criação automática da tabela

- **README.md**: Atualizado com instruções completas
  - ✅ Seção de instalação da DLL SQLite3
  - ✅ Checklist de verificação
  - ✅ Solução de problemas

### 📚 Documentação

- **SQLITE_SETUP.md**: Novo guia completo de instalação
- **CORRECOES_SQLITE.md**: Documentação das correções realizadas

### ⚠️ Breaking Changes

- **Obrigatório**: Instalar `sqlite3.dll` na pasta `Libraries` do MT5
- **Obrigatório**: Habilitar "Allow DLL imports" nas opções do MT5
- **Removido**: Sistema de fallback CSV/JSON/TXT (não funciona mais)

### 🔧 Requisitos

- MetaTrader 5
- Windows 64-bit
- SQLite3 DLL (64-bit)
- "Allow DLL imports" habilitado no MT5

## [1.0.0] - Versão Inicial

- Implementação inicial com fallback CSV/JSON (removido)

