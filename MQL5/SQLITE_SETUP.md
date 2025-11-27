# Configuração SQLite3 DLL para MetaTrader 5

## 📋 Pré-requisitos

- MetaTrader 5 instalado
- Windows 64-bit
- Permissões de administrador (para copiar DLL)

## 🔧 Passo a Passo

### 1. Baixar SQLite3 DLL

**Opção 1 - Repositório MQL5-SQLite3 (Recomendado):**
```
https://github.com/willykornieko/MQL5-SQLite3
```
Este repositório já contém uma DLL testada e compatível com MQL5.

**Opção 2 - SQLite Oficial:**
```
https://www.sqlite.org/download.html
```
Baixe "Precompiled Binaries for Windows" → "sqlite-dll-win64-x64-xxxxx.zip"

### 2. Localizar Pasta Libraries do MT5

1. Abra o MetaEditor
2. Clique em **File → Open Data Folder**
3. Navegue até a pasta **MQL5 → Libraries**
4. Caminho completo geralmente é:
   ```
   C:\Users\[SeuUsuário]\AppData\Roaming\MetaQuotes\Terminal\[ID_do_Terminal]\MQL5\Libraries\
   ```

### 3. Copiar DLL

1. Extraia o arquivo `sqlite3.dll` do ZIP baixado
2. Copie `sqlite3.dll` para a pasta `Libraries` identificada no passo anterior
3. **IMPORTANTE:** O nome do arquivo deve ser exatamente `sqlite3.dll` (minúsculas)

### 4. Habilitar DLL Imports no MT5

1. Abra o MetaTrader 5
2. Vá em **Tools → Options** (ou pressione `Ctrl+O`)
3. Clique na aba **Expert Advisors**
4. **MARQUE** a opção:
   ```
   ☑ Allow DLL imports
   ```
5. Clique em **OK**

### 5. Verificar Instalação

1. Compile o EA `lunardi-trade.mq5` no MetaEditor
2. Se compilar sem erros sobre DLL, a instalação está correta
3. Se aparecer erro como:
   ```
   'sqlite3_open' - cannot find function in DLL
   ```
   Verifique:
   - Se o arquivo está na pasta `Libraries`
   - Se o nome está correto (`sqlite3.dll`)
   - Se "Allow DLL imports" está marcado
   - Se a DLL é 64-bit (não 32-bit)

## 🧪 Teste Manual

Para testar se a DLL está funcionando:

1. Compile o EA `lunardi-trade.mq5`
2. Coloque o EA em um gráfico
3. Configure o caminho do banco:
   ```
   SqliteDbPath = "C:\\lunardi-trade\\lunardi_trade.sqlite"
   ```
4. Verifique os logs no terminal do MT5
5. Se aparecer "ERRO ao abrir banco SQLite", verifique permissões do diretório

## ❌ Problemas Comuns

### Erro: "Cannot find function in DLL"

**Causa:** DLL não encontrada ou incompatível

**Solução:**
- Verifique se a DLL está na pasta `Libraries`
- Use uma DLL 64-bit
- Tente usar a DLL do repositório MQL5-SQLite3

### Erro: "DLL calls are not allowed"

**Causa:** DLL imports não habilitados

**Solução:**
- Tools → Options → Expert Advisors → ☑ Allow DLL imports

### Erro: "Cannot open database file"

**Causa:** Permissões ou caminho incorreto

**Solução:**
- Crie o diretório `C:\lunardi-trade\` manualmente
- Dê permissões de escrita para todos os usuários
- Use barras duplas no caminho: `C:\\lunardi-trade\\`

## 📚 Referências

- SQLite Official: https://www.sqlite.org/
- MQL5 SQLite3 Wrapper: https://github.com/willykornieko/MQL5-SQLite3
- Documentação MQL5 DLL: https://www.mql5.com/en/docs/basis/function/import

## ✅ Checklist Final

- [ ] `sqlite3.dll` copiada para `MQL5/Libraries/`
- [ ] "Allow DLL imports" habilitado no MT5
- [ ] EA compila sem erros
- [ ] Diretório `C:\lunardi-trade\` criado
- [ ] Permissões de escrita configuradas
- [ ] Caminho do banco configurado corretamente

