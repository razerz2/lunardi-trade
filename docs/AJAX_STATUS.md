# Sistema de Atualização AJAX - Status do Robô

## Visão Geral

O sistema de status do robô utiliza AJAX para atualização quase em tempo real (500ms), sem recarregar a página inteira. Isso proporciona uma experiência de monitoramento fluida e eficiente.

## Arquitetura

### Backend (Laravel)

**Rotas JSON:**
- **URL Global (legado):** `/robot/status/json` - Status global do robô
- **URL por Símbolo:** `/robot/symbol/{symbol}/json` - Status de um símbolo específico
- **URL Lista:** `/robot/symbols/json` - Lista de todos os símbolos com status
- **Método:** GET
- **Middleware:** `auth`
- **Retorna:** JSON com todos os campos do `symbol_robot_status`

**Controller (por símbolo):**
```php
Route::get('/robot/symbol/{symbol}/json', function ($symbol) {
    $status = SymbolRobotStatus::where('symbol', $symbol)->first();
    if (!$status) {
        $status = new SymbolRobotStatus();
        $status->symbol = $symbol;
        $status->current_stage = 'idle';
        $status->message = 'Aguardando dados do EA';
    }
    return response()->json($status);
})->name('robot.symbol.json');
```

### Frontend (JavaScript)

**Atualização Automática:**
- Intervalo: 500ms (2 requisições por segundo)
- Método: `fetch()` API nativa do JavaScript
- Sem recarregar a página

**Elementos Atualizados:**
1. Badge de etapa atual (com cores dinâmicas)
2. Mensagem descritiva
3. Último POI (JSON formatado)
4. Sinal de Volume (badge colorido)
5. Último CHoCH (JSON formatado)
6. Último Order Block (JSON formatado)
7. Erros (se houver)
8. Timestamp da última atualização

## Funcionalidades

### Indicador Visual de Status

- 🟢 **Verde** - Conexão funcionando
- 🔴 **Vermelho** - Erro ao carregar
- Piscando - Atualização ativa

### Formatação Automática

- **Stages:** Convertidos de `snake_case` para `Title Case`
- **Timestamps:** Formato relativo (ex: "5 segundos atrás")
- **JSON:** Formatado com indentação (2 espaços)
- **Badges:** Cores dinâmicas baseadas no estado

### Tratamento de Erros

- Erros de rede são capturados e exibidos
- Indicador visual muda para vermelho em caso de erro
- Tentativas continuam a cada 500ms mesmo com erro

## Segurança

### Autenticação
- ✅ Rota protegida com middleware `auth`
- ✅ CSRF token incluído nos headers
- ✅ Apenas usuários autenticados podem acessar

### Validação
- ✅ Tratamento de erros no backend
- ✅ Validação de dados no frontend
- ✅ Sanitização de JSON antes de exibir

## Performance

### Otimizações Implementadas

1. **Intervalo de 500ms:**
   - Balanceamento entre atualização rápida e uso de recursos
   - 2 requisições/segundo (120 req/minuto)

2. **Atualização Seletiva:**
   - Apenas elementos necessários são atualizados
   - Não recarrega toda a página

3. **Cache do DOM:**
   - Elementos são obtidos uma vez e reutilizados
   - Não há queries repetidas ao DOM

4. **Tratamento de Erros Leve:**
   - Erros não bloqueiam atualizações futuras
   - Mensagens de erro são mínimas

### Consumo de Recursos

- **Rede:** ~1-2 KB por requisição
- **CPU:** Mínimo (apenas atualização de DOM)
- **Memória:** Constante (sem vazamentos)

## Como Funciona

### Fluxo de Atualização

```
1. Página carrega
   ↓
2. JavaScript inicia intervalo (500ms)
   ↓
3. fetch() → /robot/status/json
   ↓
4. Backend busca status do símbolo no SQLite (`symbol_robot_status`)
   ↓
5. Retorna JSON
   ↓
6. JavaScript atualiza DOM
   ↓
7. Aguarda 500ms
   ↓
8. Volta ao passo 3
```

### Código JavaScript

```javascript
function updateStatus() {
    fetch("/robot/status/json", {
        method: 'GET',
        headers: {
            'Accept': 'application/json',
            'X-Requested-With': 'XMLHttpRequest',
            'X-CSRF-TOKEN': document.querySelector('meta[name="csrf-token"]').content
        }
    })
    .then(response => response.json())
    .then(data => {
        // Atualizar elementos do DOM
    })
    .catch(err => {
        // Tratar erro
    });
}

setInterval(updateStatus, 500);
updateStatus(); // Primeira chamada imediata
```

## Estados Visuais

### Badges de Stage

| Estado | Cor | Descrição |
|--------|-----|-----------|
| `idle` | Cinza | Aguardando |
| `scanning_htf` | Azul | Escaneando HTF |
| `in_poi` | Amarelo | Dentro do POI |
| `checking_volume` | Roxo | Verificando volume |
| `volume_ok` | Verde | Volume OK |
| `awaiting_choch` | Laranja | Aguardando Change of Character |
| `awaiting_retest` | Índigo | Aguardando reteste do Order Block |
| `entry_triggered` | Verde escuro | Entrada executada |
| `entry_blocked` | Amarelo (destaque) | Entrada bloqueada |
| `entry_error` | Vermelho (destaque) | Erro na entrada |
| `trade_management` | Verde-água | Gerenciando trades |
| `error` | Vermelho | Erro geral |

**Stages legados (compatibilidade):**
- `waiting_choch` → mapeado para `awaiting_choch`
- `choch_detected` → mapeado para `awaiting_retest`
- `waiting_retest` → mapeado para `awaiting_retest`

## Troubleshooting

### Status não atualiza

**Sintomas:** Indicador sempre vermelho

**Soluções:**
1. Verificar console do navegador (F12)
2. Verificar se o usuário está autenticado
3. Verificar se a rota está acessível
4. Verificar se existe registro para o símbolo em `symbol_robot_status`
5. Verificar se o símbolo está sincronizado em `trading_symbols`

### Atualização muito lenta

**Sintomas:** Mudanças aparecem com delay

**Soluções:**
1. Verificar conexão de rede
2. Verificar performance do SQLite
3. Verificar logs do servidor Laravel

### JSON não formatado

**Sintomas:** JSON aparece em uma linha

**Soluções:**
1. Verificar se o campo é válido JSON
2. Verificar se o cast 'array' está funcionando
3. Verificar console do navegador para erros

## Melhorias Futuras

### Possíveis Otimizações

1. **WebSockets:** Para atualização verdadeira em tempo real
2. **Server-Sent Events (SSE):** Alternativa mais simples que WebSockets
3. **Debounce:** Reduzir requisições se não houver mudanças
4. **Cache:** Cachear status no backend para reduzir queries

### Funcionalidades Adicionais

1. **Histórico:** ✅ Implementado - histórico de etapas em `symbol_status_history`
2. **Gráficos:** ✅ Implementado - gráfico de histórico de etapas por símbolo
3. **Alertas:** Notificações quando estados específicos ocorrem (futuro)
4. **Controle por Símbolo:** ✅ Implementado - controle independente por ativo

## Conclusão

O sistema de atualização AJAX fornece monitoramento quase em tempo real com baixo consumo de recursos e experiência de usuário fluida. A implementação atual é eficiente e escalável para as necessidades do sistema.

