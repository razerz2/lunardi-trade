# Troubleshooting - Erro "Access violation" na DLL SQLite

## 🔴 Erro Comum

```
Access violation at 0x00007FFA483AB095 read to 0x0000000002202120 
in 'sqlite3.dll'
```

## 🔍 Causas Possíveis

### 1. DLL Incompatível ou Corrompida
- DLL de versão errada (32-bit vs 64-bit)
- DLL corrompida durante download
- DLL de fonte não confiável

### 2. DLL Não Encontrada ou Localização Incorreta
- DLL não está na pasta `MQL5\Libraries\`
- Nome do arquivo incorreto (deve ser exatamente `sqlite3.dll`)
- DLL em localização diferente

### 3. Permissões ou Configuração do MT5
- "Allow DLL imports" não está habilitado
- Permissões insuficientes no diretório do banco
- Antivírus bloqueando a DLL

### 4. Caminho do Banco de Dados
- Caminho incorreto (sem barras duplas)
- Diretório não existe
- Sem permissões de escrita

## ✅ Soluções Passo a Passo

### Solução 1: Verificar e Reinstalar a DLL

1. **Remover DLL antiga:**
   - Vá em: `C:\Users\[SeuUsuário]\AppData\Roaming\MetaQuotes\Terminal\[ID]\MQL5\Libraries\`
   - Delete `sqlite3.dll` se existir

2. **Baixar DLL compatível:**
   - **RECOMENDADO:** https://github.com/willykornieko/MQL5-SQLite3
   - Ou: https://www.sqlite.org/download.html (versão win64-x64)

3. **Copiar DLL:**
   - Extraia `sqlite3.dll` do ZIP
   - Copie para `MQL5\Libraries\`
   - **IMPORTANTE:** Nome deve ser exatamente `sqlite3.dll` (minúsculas)

4. **Verificar:**
   - Arquivo deve ter aproximadamente 1.5-2 MB
   - Data de modificação recente

### Solução 2: Habilitar DLL Imports

1. Abra MetaTrader 5
2. Vá em **Tools → Options** (ou `Ctrl+O`)
3. Clique na aba **Expert Advisors**
4. **MARQUE** a opção:
   ```
   ☑ Allow DLL imports
   ```
5. Clique em **OK**
6. **Reinicie o MetaTrader 5**

### Solução 3: Verificar Caminho do Banco

1. **Criar diretório manualmente:**
   ```
   C:\lunardi-trade\
   ```

2. **Configurar caminho no EA:**
   - Use barras duplas: `C:\\lunardi-trade\\lunardi_trade.sqlite`
   - Ou barras simples: `C:/lunardi-trade/lunardi_trade.sqlite`

3. **Verificar permissões:**
   - Clique com botão direito no diretório
   - Propriedades → Segurança
   - Garanta permissões de escrita

### Solução 4: Verificar Antivírus

1. Adicione exceção para:
   - Pasta `MQL5\Libraries\`
   - Arquivo `sqlite3.dll`
   - Diretório `C:\lunardi-trade\`

2. Ou desative temporariamente para teste

### Solução 5: Usar DLL do Repositório MQL5-SQLite3

Este é o método mais confiável:

1. Acesse: https://github.com/willykornieko/MQL5-SQLite3
2. Baixe o repositório completo
3. Copie `sqlite3.dll` da pasta do repositório
4. Cole em `MQL5\Libraries\`

## 🧪 Teste de Verificação

Após aplicar as soluções:

1. **Recompile o EA** (F7 no MetaEditor)
2. **Reinicie o MetaTrader 5**
3. **Anexe o EA ao gráfico**
4. **Verifique os logs:**

   Se funcionar, você verá:
   ```
   [SQLite] Tentando abrir banco de dados...
   [SQLite] ✓ Banco de dados aberto com sucesso
   ```

   Se ainda falhar, verá:
   ```
   [SQLite] ERRO ao abrir banco SQLite...
   ```

## 📋 Checklist Completo

- [ ] DLL `sqlite3.dll` está em `MQL5\Libraries\`
- [ ] Nome do arquivo é exatamente `sqlite3.dll` (minúsculas)
- [ ] DLL é versão 64-bit (win64-x64)
- [ ] "Allow DLL imports" está habilitado no MT5
- [ ] MetaTrader 5 foi reiniciado após habilitar DLL imports
- [ ] Diretório `C:\lunardi-trade\` existe
- [ ] Caminho do banco está correto (barras duplas)
- [ ] Permissões de escrita no diretório
- [ ] Antivírus não está bloqueando
- [ ] EA foi recompilado após mudanças

## 🆘 Se Nada Funcionar

1. **Tente uma DLL diferente:**
   - Baixe de outra fonte
   - Use a DLL do repositório MQL5-SQLite3

2. **Verifique logs detalhados:**
   - Abra Toolbox → Experts
   - Procure por mensagens `[SQLite]`

3. **Teste em conta demo:**
   - Algumas configurações podem variar

4. **Contate suporte:**
   - Envie os logs completos do erro
   - Informe versão do Windows
   - Informe versão do MetaTrader 5

## 📚 Referências

- Repositório MQL5-SQLite3: https://github.com/willykornieko/MQL5-SQLite3
- SQLite Oficial: https://www.sqlite.org/download.html
- Documentação MQL5 DLL: https://www.mql5.com/en/docs/basis/function/import

