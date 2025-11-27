# Índice de Documentação - Lunardi Trade

Bem-vindo à documentação do sistema Lunardi Trade. Este índice organiza todos os documentos do projeto para facilitar a navegação.

## 📚 Documentação Principal

### Guias de Instalação

- **[README.md](../README.md)** - Documentação principal do projeto
  - Estrutura do projeto
  - Instalação completa (MQL5 + Laravel)
  - Configuração do banco de dados
  - Credenciais padrão
  - Troubleshooting

- **[INSTALACAO.md](../lunardi-trade-panel/INSTALACAO.md)** - Guia de instalação do painel Laravel

### Documentação Técnica MQL5

- **[MQL5/CHANGELOG.md](../MQL5/CHANGELOG.md)** - Changelog das versões do EA
- **[MQL5/SQLITE_SETUP.md](../MQL5/SQLITE_SETUP.md)** - Guia de instalação da DLL SQLite3
- **[MQL5/CORRECOES_SQLITE.md](../MQL5/CORRECOES_SQLITE.md)** - Documentação das correções SQLite

## 🔧 Funcionalidades do Sistema

### Controle por Símbolo

- **[IMPLEMENTACAO_CONTROLE_POR_SIMBOLO.md](IMPLEMENTACAO_CONTROLE_POR_SIMBOLO.md)** - Implementação completa do controle por símbolo
  - Estrutura de banco de dados
  - Models e Controllers
  - Views e rotas
  - Status final da implementação

- **[MUDANCAS_CONTROLE_POR_SIMBOLO.md](MUDANCAS_CONTROLE_POR_SIMBOLO.md)** - Mudanças necessárias no MQL5 para controle por símbolo
  - Atualizações em `ControlFlags.mqh`
  - Atualizações em `DatabaseLogger.mqh`
  - Queries atualizadas

### Sistema de Status do Robô

- **[ROBOT_STATUS.md](ROBOT_STATUS.md)** - Sistema de monitoramento de status
  - Tabela `symbol_robot_status`
  - Todos os stages possíveis
  - Fluxo de estados
  - Integração EA ↔ Laravel

- **[MUDANCAS_HISTORICO_ETAPAS_MQL5.md](MUDANCAS_HISTORICO_ETAPAS_MQL5.md)** - Histórico de etapas
  - Tabela `symbol_status_history`
  - Implementação no `DatabaseLogger.mqh`
  - Gráfico de histórico

### Sistema AJAX

- **[AJAX_STATUS.md](AJAX_STATUS.md)** - Sistema de atualização AJAX
  - Arquitetura
  - Rotas JSON
  - Atualização em tempo real (500ms)
  - Performance e otimizações

- **[REVISAO_AJAX.md](REVISAO_AJAX.md)** - Revisão final do sistema AJAX
  - Checklist de implementação
  - Segurança
  - Performance
  - Status de aprovação

### Interface Web

- **[AJUSTES_INTERFACE_WEB.md](AJUSTES_INTERFACE_WEB.md)** - Ajustes na interface web
  - Novos stages mapeados
  - Cores e ícones
  - Compatibilidade
  - Arquivos modificados

## 📊 Stages do Robô

O sistema possui os seguintes stages (etapas) do robô:

| Stage | Descrição | Quando Ocorre |
|-------|-----------|---------------|
| `idle` | Aguardando | Robô iniciado, parado, ou aguardando novo setup |
| `scanning_htf` | Escaneando HTF | Analisando estrutura de mercado no Higher Time Frame |
| `in_poi` | Dentro do POI | Preço entrou em uma zona Supply/Demand |
| `checking_volume` | Verificando Volume | Analisando divergência de volume ou HVN |
| `volume_ok` | Volume Confirmado | Volume confirmado, prosseguindo com setup |
| `awaiting_choch` | Aguardando CHoCH | Setup candidato identificado, aguardando Change of Character |
| `awaiting_retest` | Aguardando Reteste | CHoCH detectado, aguardando reteste do Order Block |
| `entry_triggered` | Entrada Executada | Trade foi aberto com sucesso |
| `entry_blocked` | Entrada Bloqueada | Entrada bloqueada (ex: limite de posições atingido) |
| `entry_error` | Erro na Entrada | Erro ao tentar executar entrada |
| `trade_management` | Gerenciando Trades | Gerenciando posições abertas |
| `error` | Erro | Ocorreu um erro durante processamento |

Para mais detalhes, consulte [ROBOT_STATUS.md](ROBOT_STATUS.md).

## 🔄 Fluxo de Estados

```
idle
  ↓
scanning_htf (busca POIs)
  ↓
in_poi (preço dentro da zona)
  ↓
checking_volume (analisa volume)
  ↓
volume_ok (volume confirmado)
  ↓
awaiting_choch (aguardando Change of Character)
  ↓
awaiting_retest (CHoCH detectado, aguardando reteste do OB)
  ↓
entry_triggered (trade aberto) OU entry_blocked OU entry_error
  ↓
trade_management (gerenciando) OU idle (se bloqueado/erro)
  ↓
idle (volta ao início)
```

## 🗄️ Estrutura do Banco de Dados

### Tabelas Principais

- **symbol_control_flags** - Controle por símbolo (start/stop/restart por ativo)
- **symbol_robot_status** - Status detalhado por símbolo (etapas, POIs, CHoCH, Order Blocks)
- **symbol_status_history** - Histórico de etapas por símbolo
- **trading_symbols** - Símbolos sincronizados do MetaTrader
- **trades** - Registro de todas as operações
- **system_flags** - Flags de sistema (ex: request_symbols_resync)
- **log_entries** - Mensagens de log do EA

### Tabelas Legadas

- **control_flags** - Substituída por `symbol_control_flags`
- **robot_status** - Substituída por `symbol_robot_status`

## 🚀 Início Rápido

1. **Instalar SQLite3 DLL** → Ver [MQL5/SQLITE_SETUP.md](../MQL5/SQLITE_SETUP.md)
2. **Configurar EA** → Ver [README.md](../README.md)
3. **Instalar Painel Laravel** → Ver [README.md](../README.md)
4. **Acessar Interface** → `http://localhost:8000`
5. **Configurar Símbolos** → Menu "Configuração" → Sincronizar símbolos

## 📝 Convenções de Documentação

- ✅ = Implementado e completo
- ⚠️ = Em andamento ou requer atenção
- ❌ = Removido ou descontinuado
- 🔄 = Em atualização
- 📋 = Planejado para o futuro

## 🔍 Busca Rápida

- **Instalação:** [README.md](../README.md) | [MQL5/SQLITE_SETUP.md](../MQL5/SQLITE_SETUP.md)
- **Controle por Símbolo:** [IMPLEMENTACAO_CONTROLE_POR_SIMBOLO.md](IMPLEMENTACAO_CONTROLE_POR_SIMBOLO.md)
- **Status do Robô:** [ROBOT_STATUS.md](ROBOT_STATUS.md)
- **AJAX:** [AJAX_STATUS.md](AJAX_STATUS.md) | [REVISAO_AJAX.md](REVISAO_AJAX.md)
- **Interface Web:** [AJUSTES_INTERFACE_WEB.md](AJUSTES_INTERFACE_WEB.md)
- **Histórico:** [MUDANCAS_HISTORICO_ETAPAS_MQL5.md](MUDANCAS_HISTORICO_ETAPAS_MQL5.md)

## 📅 Última Atualização

**Data:** 2025-11-27
**Versão:** 2.00
**Status:** ✅ Documentação completa e atualizada

---

Para dúvidas ou sugestões sobre a documentação, consulte o código fonte ou entre em contato com a equipe de desenvolvimento.

