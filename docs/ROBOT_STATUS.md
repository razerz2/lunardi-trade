# Sistema de Monitoramento de Status do Robô

## Visão Geral

O sistema de telemetria permite monitorar em tempo real a etapa atual do robô de trading, fornecendo informações detalhadas sobre o que está acontecendo a cada momento.

## Tabela `symbol_robot_status`

A tabela `symbol_robot_status` armazena o status atual do robô **por símbolo** com os seguintes campos:

- `id` (INTEGER, PK): ID único do registro
- `symbol` (TEXT, UNIQUE): Símbolo do ativo (ex: EURUSD, XAUUSD)
- `current_stage` (TEXT): Etapa atual do robô (ver tabela abaixo)
- `message` (TEXT): Mensagem descritiva do que está acontecendo
- `last_poi` (JSON): Último POI (Point of Interest) detectado
- `last_volume_signal` (TEXT): Último sinal de volume (divergence, hvn, both, none)
- `last_choch` (JSON): Dados do último CHoCH detectado
- `last_ob` (JSON): Dados do último Order Block identificado
- `last_error` (TEXT): Último erro ocorrido (se houver)
- `created_at` (TIMESTAMP): Data de criação
- `updated_at` (TIMESTAMP): Data da última atualização

**Nota:** O sistema agora suporta controle independente por símbolo. Cada instância do EA gerencia apenas seu próprio símbolo.

## Estados Possíveis (current_stage)

| Estado | Descrição | Quando Ocorre |
|--------|-----------|---------------|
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

**Stages legados (mantidos para compatibilidade):**
- `waiting_choch` → Mapeado para `awaiting_choch`
- `choch_detected` → Substituído por `awaiting_retest`
- `waiting_retest` → Mapeado para `awaiting_retest`

## Exemplo de Registros JSON

### last_poi
```json
{
  "type": "supply",
  "price_high": 1.12345,
  "price_low": 1.12300
}
```

### last_choch
```json
{
  "detected": true
}
```

### last_ob (Order Block)
```json
{
  "direction": "up",
  "price_high": 1.12400,
  "price_low": 1.12350
}
```

## Fluxo de Estados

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

## Como o Painel Laravel Lê e Exibe

### Controller
O `SymbolRobotController` busca os registros por símbolo da tabela `symbol_robot_status` e passa para a view.

### View
As views `robot/symbols.blade.php` (lista) e `robot/symbol.blade.php` (detalhes) exibem:

1. **Status atual** com badge colorido conforme o estado
2. **Mensagem** descritiva
3. **Última atualização** com timestamp relativo
4. **Cards informativos** mostrando:
   - Último POI (JSON formatado)
   - Sinal de Volume (badge colorido)
   - Último CHoCH (JSON formatado)
   - Último Order Block (JSON formatado)
   - Último Erro (se houver, em destaque)

### Atualização Automática
As páginas atualizam automaticamente a cada 500ms via AJAX para monitoramento em tempo real.

## Como o EA Atualiza

O EA chama `dbLogger.UpdateRobotStatus()` em todos os pontos da lógica. O método identifica automaticamente o símbolo usando `Symbol()` e atualiza apenas o registro correspondente:

```cpp
// Exemplo: Escaneando HTF
dbLogger.UpdateRobotStatus("scanning_htf", "Buscando POIs no HTF");

// Exemplo: Aguardando CHoCH
dbLogger.UpdateRobotStatus("awaiting_choch", "Setup candidato identificado - POI: Supply | Volume OK");

// Exemplo: Aguardando reteste
dbLogger.UpdateRobotStatus("awaiting_retest", "CHoCH detectado - Nova tendência: Bullish | Aguardando reteste do OB");

// Exemplo: Entrada bloqueada
dbLogger.UpdateRobotStatus("entry_blocked", "Limite de posições atingido");

// Exemplo: Entrada executada
dbLogger.UpdateRobotStatus("entry_triggered", "Entrada executada - BUY | Entry: 1.12345 | SL: 1.12300 | TP: 1.12445");
```

### Funções Auxiliares de JSON

O EA possui funções auxiliares para codificar dados em JSON:

- `EncodePOIToJSON(POI &poi)`: Codifica POI em JSON
- `EncodeOrderBlockToJSON(OrderBlock &ob)`: Codifica Order Block em JSON
- `EncodeChoCHToJSON()`: Codifica CHoCH em JSON

## Exemplo de Uso no Painel

Acesse: `http://localhost:8000/robot/symbols` para ver a lista de todos os símbolos

Ou acesse: `http://localhost:8000/robot/symbol/{SYMBOL}` para ver detalhes de um símbolo específico

As páginas mostrarão em tempo real:
- ✅ Etapa atual do robô
- ✅ O que está fazendo agora
- ✅ Dados do último POI
- ✅ Sinal de volume mais recente
- ✅ Dados do CHoCH
- ✅ Dados do Order Block
- ✅ Erros, se houver
- ✅ Timestamp da última atualização

## Integração

O sistema está totalmente integrado:

1. **EA MQL5** → Atualiza `symbol_robot_status` constantemente (por símbolo)
2. **Laravel** → Lê `symbol_robot_status` e exibe no painel
3. **Tempo Real** → Atualização automática a cada 500ms via AJAX
4. **SQLite Compartilhado** → Mesmo banco usado por ambos
5. **Controle por Símbolo** → Cada instância do EA gerencia apenas seu próprio símbolo

## Troubleshooting

**Status não atualiza:**
- Verifique se o EA está rodando
- Verifique logs do EA no terminal do MT5
- Verifique se o caminho do banco está correto
- Verifique se o símbolo está sincronizado na tabela `trading_symbols`

**Erro ao acessar página:**
- Execute `php artisan migrate` para criar as tabelas
- Execute `php artisan db:seed` para criar registros iniciais

**Dados não aparecem:**
- Aguarde o EA executar pelo menos um ciclo
- Verifique se existe um registro para o símbolo na tabela `symbol_robot_status`
- Verifique se o símbolo está sendo sincronizado corretamente pelo EA

