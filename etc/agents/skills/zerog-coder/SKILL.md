---
name: zerog-coder
description: Delega tarefas de programação simples e bem definidas (ou análise multimodal local) para o agente local zerog, atuando como arquiteto e auditor do resultado. Ative quando o usuário pedir explicitamente para usar o zerog ou quando a tarefa for uma implementação isolada e bem especificada.
---

# Zerog Coder (Execução Local + Auditoria)

Esta skill permite delegar a implementação de tarefas simples e bem definidas para o agente local `zerog` (`/home/ronoaldo/.local/bin/zerog`), enquanto o agente principal (Antigravity) atua como **arquiteto e auditor**.

## Quando usar
- Quando o usuário solicitar explicitamente (ex.: "use o zerog", "delegue para o zerog").
- Para tarefas de programação simples, isoladas e bem definidas (ex.: implementar uma função/módulo pequeno, escrever testes unitários, refatorar um arquivo específico, gerar scripts pontuais).
- Para tarefas multimodais locais usando `--image` (imagens ou PDFs).

**Não use** para tarefas ambíguas, refatorações amplas em múltiplos módulos sem especificação clara, ou quando o usuário pedir explicitamente para você mesmo implementar.

## Fluxo de Trabalho

### 0. Verificar Disponibilidade
Antes de delegar, verifique se o `zerog` está instalado (`command -v zerog || test -x /home/ronoaldo/.local/bin/zerog`):
- Se **não** estiver disponível e a ativação foi automática, ignore a delegação e execute a tarefa diretamente.
- Se **não** estiver disponível e o usuário pediu explicitamente pelo `zerog`, informe que o binário não foi encontrado e interrompa a delegação.

### 1. Planejar e Formular o Prompt
Antes de chamar o `zerog`, garanta que a tarefa está clara:
- Defina exatamente quais arquivos devem ser lidos ou alterados.
- Especifique critérios de aceitação (ex.: estilo de código, testes esperados, restrições).

### 2. Executar o `zerog`
Execute `/home/ronoaldo/.local/bin/zerog` via `run_command` com `BypassSandbox: true` (necessário para acessar o venv do `pipx` e o servidor local em `http://127.0.0.1:1234/v1`) e `NotificationTimeoutSeconds: 120` (ou maior, conforme a complexidade):

- **Para tarefas de código no workspace:**
  ```bash
  /home/ronoaldo/.local/bin/zerog -p "<prompt objetivo>" --mode auto --add-dir <caminho-do-workspace>
  ```
- **Para tarefas apenas de leitura/análise ou multimodais:**
  ```bash
  /home/ronoaldo/.local/bin/zerog -p "<prompt objetivo>" --image <caminho-do-arquivo>
  ```

> **Nota:** Se precisar selecionar um modelo específico, adicione `-m <alias-do-modelo>`.

### 3. Auditar e Validar o Resultado (Obrigatório)
Nunca considere a tarefa concluída apenas porque o `zerog` retornou código `0`:
1. Inspecione as alterações feitas (ex.: `git diff` ou `read_file` nos arquivos modificados).
2. Verifique se o código segue as regras do projeto, não duplica lógica e não introduz dependências desnecessárias.
3. Execute os testes ou validações aplicáveis no workspace.
4. Se houver falhas, corrija pontualmente ou execute o `zerog` novamente com instruções específicas sobre o que ajustar.
5. Apresente ao usuário um resumo claro do que o `zerog` implementou e do que foi validado na auditoria.
