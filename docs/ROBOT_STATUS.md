# Sistema de Monitoramento de Status do Robô

## Visão Geral

O sistema de telemetria permite monitorar em tempo real a etapa atual do robô de trading, fornecendo informações detalhadas sobre o que está acontecendo a cada momento.

## Tabela `robot_status`

A tabela `robot_status` armazena o status atual do robô com os seguintes campos:

- `id` (INTEGER, PK): Sempre ID = 1 (único registro)
- `current_stage` (TEXT): Etapa atual do robô (ver tabela abaixo)
- `message` (TEXT): Mensagem descritiva do que está acontecendo
- `last_poi` (JSON): Último POI (Point of Interest) detectado
- `last_volume_signal` (TEXT): Último sinal de volume (divergence, hvn, both, none)
- `last_choch` (JSON): Dados do último CHoCH detectado
- `last_ob` (JSON): Dados do último Order Block identificado
- `last_error` (TEXT): Último erro ocorrido (se houver)
- `created_at` (TIMESTAMP): Data de criação
- `updated_at` (TIMESTAMP): Data da última atualização

## Estados Possíveis (current_stage)

| Estado | Descrição | Quando Ocorre |
|--------|-----------|---------------|
| `idle` | Aguardando | Robô iniciado, parado, ou aguardando novo setup |
| `scanning_htf` | Escaneando HTF | Analisando estrutura de mercado no Higher Time Frame |
| `in_poi` | Dentro do POI | Preço entrou em uma zona Supply/Demand |
| `checking_volume` | Verificando Volume | Analisando divergência de volume ou HVN |
| `volume_ok` | Volume Confirmado | Volume confirmado, prosseguindo com setup |
| `choch_detected` | CHoCH Detectado | Change of Character detectado no LTF |
| `waiting_retest` | Aguardando Reteste | Aguardando reteste do Order Block |
| `entry_triggered` | Entrada Executada | Trade foi aberto com sucesso |
| `trade_management` | Gerenciando Trades | Gerenciando posições abertas |
| `error` | Erro | Ocorreu um erro durante processamento |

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
choch_detected (CHoCH detectado)
  ↓
waiting_retest (aguardando reteste do OB)
  ↓
entry_triggered (trade aberto)
  ↓
trade_management (gerenciando)
  ↓
idle (volta ao início)
```

## Como o Painel Laravel Lê e Exibe

### Controller
O `RobotStatusController` busca o registro com `id = 1` e passa para a view.

### View
A view `robot/status.blade.php` exibe:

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
A página atualiza automaticamente a cada 5 segundos via JavaScript.

## Como o EA Atualiza

O EA chama `dbLogger.UpdateRobotStatus()` em todos os pontos da lógica:

```cpp
// Exemplo: Escaneando HTF
dbLogger.UpdateRobotStatus("scanning_htf", "Buscando POIs no HTF");

// Exemplo: POI detectado
string poiJson = EncodePOIToJSON(poi);
dbLogger.UpdateRobotStatus("in_poi", "Preço dentro da zona POI", poiJson);

// Exemplo: Volume confirmado
dbLogger.UpdateRobotStatus("volume_ok", "Volume confirmado", poiJson, "divergence");
```

### Funções Auxiliares de JSON

O EA possui funções auxiliares para codificar dados em JSON:

- `EncodePOIToJSON(POI &poi)`: Codifica POI em JSON
- `EncodeOrderBlockToJSON(OrderBlock &ob)`: Codifica Order Block em JSON
- `EncodeChoCHToJSON()`: Codifica CHoCH em JSON

## Exemplo de Uso no Painel

Acesse: `http://localhost:8000/robot/status`

A página mostrará em tempo real:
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

1. **EA MQL5** → Atualiza `robot_status` constantemente
2. **Laravel** → Lê `robot_status` e exibe no painel
3. **Tempo Real** → Atualização automática a cada 5 segundos
4. **SQLite Compartilhado** → Mesmo banco usado por ambos

## Troubleshooting

**Status não atualiza:**
- Verifique se o EA está rodando
- Verifique logs do EA no terminal do MT5
- Verifique se o caminho do banco está correto

**Erro ao acessar página:**
- Execute `php artisan migrate` para criar a tabela
- Execute `php artisan db:seed --class=RobotStatusSeeder` para criar registro inicial

**Dados não aparecem:**
- Aguarde o EA executar pelo menos um ciclo
- Verifique se o registro com `id = 1` existe no banco

