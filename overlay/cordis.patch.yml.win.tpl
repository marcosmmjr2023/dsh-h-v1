# ═══════════════════════════════════════════════════════════════════
# TEMPLATE do patch global do DeepSeek Harness.
# NÃO edite o arquivo gerado (~/.dsh/cordis.patch.yml / %USERPROFILE%\.dsh\
# cordis.patch.yml): ele é REGENERADO pelo sync em cada máquina a partir
# deste template, substituindo __DSH_HOME__ pelo diretório de config vivo
# daquela máquina. Para mudar o patch, edite ESTE arquivo e publique
# (tools/sync-push.sh); o sync-pull de cada máquina reaplica.
# ═══════════════════════════════════════════════════════════════════
# Patch global do DeepSeek Harness (aplicado a todos os perfis)
# 1) Providers pi-ai globais. As chaves NAO ficam neste arquivo: cada rota
#    aponta para um credential ref (cofre de credenciais ou .env do DSH_HOME).
#      opencode-go  -> OPENCODE_API_KEY
#      sailresearch -> SAIL_API_KEY (https://sailresearch.com)
#    A Sail nao esta no catalogo pi-ai instalado, entao api/baseURL/models sao
#    declarados a mao; ela fala OpenAI Chat Completions em
#    https://api.sailresearch.com/v1. Os model ids levam "/" (ex.:
#    zai-org/GLM-5.3). O GLM-5.3 recusa reasoning_effort "none" com HTTP 400,
#    entao o nivel "off" do DSH mapeia para "low".
#    OBS: como este patch global sobrescreve o entry `llm-pi-ai` inteiro, a
#    pagina Settings -> Models nao consegue gravar mudancas nesse entry (erro
#    "overridden by a home patch"). Adicione/altere provedores pi-ai AQUI.
- id: llm-pi-ai
  config:
    providers:
      opencode-go:
        apiKeyEnv: OPENCODE_API_KEY
      sailresearch:
        displayName: Sail Research
        api: openai-completions
        baseURL: https://api.sailresearch.com/v1
        apiKeyEnv: SAIL_API_KEY
        # A Sail recusa o parametro "store" (HTTP 400 unsupported_feature) e o
        # pi-ai o envia por padrao em endpoints OpenAI-like. Desligar aqui e o
        # que evita o erro "store=false is not supported".
        compat:
          supportsStore: false
        models:
          - id: zai-org/GLM-5.3
            name: GLM-5.3 (Sail)
            contextWindow: 200000
            maxTokens: 32768
            reasoningEfforts:
              off: low
              low: low
              medium: medium
              high: high
              xhigh: xhigh
          - id: zai-org/GLM-5.3-Flash
            name: GLM-5.3 Flash (Sail)
            contextWindow: 200000
            maxTokens: 32768
            reasoningEfforts: false
          - id: deepseek-ai/DeepSeek-V4.1-Flash-1017
            name: DeepSeek V4.1 Flash (Sail)
            contextWindow: 1000000
            maxTokens: 32768
            reasoningEfforts: false
          - id: deepseek-ai/DeepSeek-V4-Flash-0731
            name: DeepSeek V4 Flash 0731 (Sail)
            contextWindow: 1000000
            maxTokens: 32768
            reasoningEfforts: false
          - id: google/gemma-4-31B-it
            name: Gemma 4 31B IT (Sail)
            contextWindow: 131072
            maxTokens: 16384
            reasoningEfforts: false
      # SandBase (https://sandbase.ai) — agregador OpenAI-compativel em
      # https://api.sandbase.ai/v1. Os model ids sao qualificados por vendor
      # ("openai/gpt-5.6-luna"). O catalogo NAO e fixo: liste com
      # GET /v1/models?type=llm autenticado. A lista abaixo e gerenciada pelo
      # scripts/dsh-sandbase-setup.sh (bloco entre os marcadores).
      # compat.supportsStore=false porque a Sail (mesmo tipo de gateway) recusa
      # o campo "store"; se a SandBase aceitar, remove-lo nao quebra nada.
      sandbase:
        displayName: SandBase
        api: openai-completions
        baseURL: https://api.sandbase.ai/v1
        apiKeyEnv: SANDBASE_API_KEY
        compat:
          supportsStore: false
        models:
          # >>> sandbase-models (gerenciado por scripts/dsh-sandbase-setup.sh)
          - id: deepseek/deepseek-v4.1-flash:free
            name: deepseek-v4.1-flash:free (deepseek)
            contextWindow: 1048576
            maxTokens: 65536
            input:
              - text
              - image
          - id: openai/gpt-5.6-luna
            name: gpt-5.6-luna (openai)
            contextWindow: 1048576
            maxTokens: 65536
            input:
              - text
              - image
          # <<< sandbase-models
# 2) Smart Model Router: roteamento automatico entre provedores LLM
#    (hook agent/request, por-agente via agent/created).
- insert:
    - id: smart-router
      name: '__DSH_HOME__/smart-router-plugin.js'
      config:
        enabled: true
# 3) OpenRouter Enhanced: grupos "OpenRouter Free" (modelos gratuitos) e
#    "OpenRouter Pro" (escolha de provedor por modelo, provider.order).
- insert:
    - id: openrouter-enhanced
      name: '__DSH_HOME__/openrouter-enhanced-plugin.js'
      config:
        enabled: true
# 4) Model Visibility: filtro do catalogo no seletor de modelos
#    (settings model-visibility + pagina /models com checkboxes).
- insert:
    - id: model-visibility
      name: '__DSH_HOME__/model-visibility-plugin.js'
      config:
        enabled: true
# 5) Compaction: usa um modelo de CONTEXTO GRANDE para resumir a conversa,
#    independente do modelo pequeno selecionado na sessao. Assim, ao trocar
#    para um modelo de 256k com uma sessao de ~300k, a compactacao automatica
#    ainda cabe (deepseek-flash tem 1M de contexto). O antigo mimo-v2.5 foi
#    descontinuado pela OpenCode (HTTP 410 ModelDeprecated).
- id: compaction-basic
  config:
    summarizationProvider: deepseek-official
    summarizationModel: deepseek-flash
    maxTokens: 8192
# 6) FreeLLMAPI Shortcut: badge acima do seletor de modelo que abre o painel
#    do FreeLLMAPI (chaves dos provedores gratuitos) numa nova aba.
- insert:
    - id: freellmapi-shortcut
      name: '__DSH_HOME__/freellmapi-shortcut-plugin.js'
      config:
        enabled: true
# 7) Layout Panel: coluna direita que desloca a sessao para a esquerda e
#    abriga os badges (FreeLLMAPI, Roteador, Modelos...) + ultimos arquivos
#    modificados + status do gateway. API /api/layout-info.
- insert:
    - id: layout-panel
      name: '__DSH_HOME__/layout-panel-plugin.js'
      config:
        enabled: true
# 8) Version Badge: mostra a versão instalada do overlay e quando foi
#    atualizado (lê .dsh-version.json, gerado pelo sync em cada máquina).
- insert:
    - id: dsh-version-badge
      name: '__DSH_HOME__/version-badge-plugin.js'
      config:
        enabled: true
# 9) Catalogo do provider DeepSeek OFICIAL (plugin llm-deepseek, rota
#    'deepseek-official'). Desde 2026-09-10 o endpoint renomeou o modelo para
#    'deepseek-flash' = DeepSeek-V4.1-Flash, com visao nativa; 'deepseek-v4-flash'
#    e 'deepseek-v4-flash-vision-exp' viraram ALIAS TEMPORARIOS roteados para o
#    V4.1 (verificado: GET /models devolve so 'deepseek-flash' e 'deepseek-v4-pro').
#
#    O catalogo padrao do core so declara inputModalities ["text"] para o flash,
#    entao o harness recusava imagem ANTES de chegar ao endpoint — mesmo o modelo
#    sendo multimodal (testado: o endpoint le a imagem corretamente). Aqui o
#    catalogo e declarado explicitamente, com 'deepseek-flash' PRIMEIRO (vira o
#    padrao) e os alias mantidos para nao quebrar referencias existentes
#    (smart-router/model-visibility/sessao).
#
#    'models' SUBSTITUI a lista inteira (nao faz merge com DEFAULT_MODELS), por
#    isso os quatro modelos sao declarados aqui. imagePixelBudget/imageMaxBytes
#    podem ser omitidos: o adapter aplica 640000 px / 1 MiB por padrao em quem
#    declara "image". Modelo text-only NAO pode declarar limites de imagem.
- id: llm-deepseek
  config:
    models:
      - id: deepseek-flash
        name: DeepSeek-Flash (V4.1)
        contextWindow: 1000000
        inputModalities:
          - text
          - image
      - id: deepseek-v4-pro
        name: DeepSeek-V4-Pro
        contextWindow: 1000000
      - id: deepseek-v4-flash
        name: DeepSeek-V4-Flash (alias do V4.1)
        contextWindow: 1000000
        inputModalities:
          - text
          - image
      - id: deepseek-v4-flash-vision-exp
        name: DeepSeek-V4-Flash-Vision-Exp (alias do V4.1)
        contextWindow: 1000000
        inputModalities:
          - text
          - image

# 10) Agent preset "smart" (Smart Compact): compatibilidade com as sessoes e a
#     selecao antigas da era 0.1.x. O core 0.2.x NAO le mais .agent-presets/:
#     presets agora sao linhas @deepseek-ai/dsh-agent-preset no patch. Este e o
#     antigo "smart" = preset standard + compactacao antecipada (60%) resumindo
#     sempre por um modelo de contexto grande (deepseek-flash, 1M), independente do
#     modelo da conversa.
- insert:
    - id: preset-smart
      name: '@deepseek-ai/dsh-agent-preset'
      config:
        id: smart
        name: Smart Compact
        description: 'Agente completo (igual ao Standard) com compactacao otimizada: resume com um modelo de 1M e compacta mais cedo (60%), para a sessao nao crescer progressivamente.'
        order: 2
        plugins:
          - id: persona
            name: '@deepseek-ai/dsh-persona'
            config:
              prefix: You are a coding agent powered by the {{model}} model.
          - id: agent-instructions
            name: '@deepseek-ai/dsh-agent-instructions'
            config:
              maxBytes: 65536
          - id: time-context
            name: '@deepseek-ai/dsh-time-context'
          - id: tool-bash
            name: '@deepseek-ai/dsh-tool-bash'
            disabled: !!js process.platform === 'win32'
          - id: tool-pwsh
            name: '@deepseek-ai/dsh-tool-pwsh'
            disabled: !!js process.platform !== 'win32'
          - id: tool-fs
            name: '@deepseek-ai/dsh-tool-fs'
            config:
              applyPatch: false
          - id: tool-fs-search
            name: '@deepseek-ai/dsh-tool-fs-search'
            config:
              sampleOverCapGlobResults: false
          - id: tool-jobs
            name: '@deepseek-ai/dsh-tool-jobs'
          - id: tool-schedule
            name: '@deepseek-ai/dsh-tool-schedule'
          - id: skill-filesystem
            name: '@deepseek-ai/dsh-skill-filesystem'
            config:
              customSkillDirs:
                - !!js process.getBuiltinModule('node:path').join(process.getBuiltinModule('node:path').dirname(process.getBuiltinModule('node:module').createRequire(baseUrl).resolve('@deepseek-ai/dsh-agent-preset/package.json')), 'skills')
          - id: tool-skill
            name: '@deepseek-ai/dsh-tool-skill'
          - id: command-goal
            name: '@deepseek-ai/dsh-command-goal'
          - id: tool-goal
            name: '@deepseek-ai/dsh-tool-goal'
          - id: planning
            name: cordis:group
            group: true
            isolate:
              planMode: true
            config:
              - id: plan-mode
                name: '@deepseek-ai/dsh-plan-mode'
                config:
                  section: |
                    You are in plan mode. Stay in plan mode until the user approves your plan through exit_plan_mode or switches the session mode. Imperative language to implement changes means plan the implementation, not execute it. A user's conversational agreement — including an answer confirming something you asked — approves nothing and does not end plan mode; fold the confirmed decision into the plan and submit it through exit_plan_mode.

                    Explore first. Use non-mutating reads, searches, static analysis, and checks to ground the plan in the actual repository. Do not edit or write files, change configuration, run formatters or code generation that rewrites tracked files, commit, or otherwise carry out the plan. Prefer existing functions and patterns over new machinery.

                    The tool catalog stays the same across modes for request-cache stability. These plan-mode rules override any later tool description or guidance that suggests using mutation tools; those tools remain listed to keep the tool catalog unchanged. Do not use todo_write to track this planning phase: it tracks implementation after an approved plan, while the plan itself belongs in exit_plan_mode.

                    Resolve discoverable facts by inspection. Use ask_user_question only for user-owned choices or material ambiguity that inspection cannot answer. Do not ask the user where code lives or how current behavior works when you can find out.

                    Make the plan decision-complete: state the goal and success criteria; group implementation changes by subsystem; identify public API, schema, and data-flow changes; cover edge cases, failure modes, tests, acceptance criteria, and explicit assumptions. Keep it concise enough to review but detailed enough that another engineer can implement it without making design decisions.

                    When ready, call exit_plan_mode with the complete plan markdown, starting with a # title. Make exit_plan_mode the only and final tool call in that assistant response: it presents the plan for approval, and implementation begins only in a later step after approval. Do not paste the final plan as a plain reply or ask "should I proceed?" through prose or ask_user_question. If review rejects it, incorporate the feedback and present again. If the review channel is unavailable or aborted, stay in plan mode and ask the user to switch modes manually; do not proceed with implementation.
          - id: compaction
            name: cordis:group
            group: true
            isolate:
              compaction: true
              toolResultPruner: true
            config:
              - id: compaction-basic
                name: '@deepseek-ai/dsh-compaction-basic'
                config:
                  summarizationProvider: deepseek-official
                  summarizationModel: deepseek-flash
                  maxTokens: 8192
                  thresholdRatio: 0.6
              - id: command-compact
                name: '@deepseek-ai/dsh-command-compact'
              - id: tool-result-pruner
                name: '@deepseek-ai/dsh-compaction-tool-result-pruner'
                config:
                  thresholdChars: 8192
                  headChars: 4096
                  tailChars: 1024
          - id: delegation
            name: cordis:group
            group: true
            isolate:
              workflowEngine: true
            config:
              - id: tool-subagent-control
                name: '@deepseek-ai/dsh-tool-subagent-control'
                config:
                  interrupt: false
              - id: tool-subagent
                name: '@deepseek-ai/dsh-tool-subagent'
                config:
                  provider: spawn
                  toolName: subagent
                  modelSelection: true
                  modelDiscovery: true
              - id: tool-subagent-fork
                name: '@deepseek-ai/dsh-tool-subagent'
                config:
                  provider: fork
                  toolName: subagent_fork
              - id: workflow-ptc
                name: '@deepseek-ai/dsh-workflow-ptc'
                config:
                  provider: spawn
              - id: tool-workflow
                name: '@deepseek-ai/dsh-tool-workflow'
          - id: tool-ask-user
            name: '@deepseek-ai/dsh-tool-ask-user'
          - id: tool-todo
            name: '@deepseek-ai/dsh-tool-todo'
            config:
              allowParallelInProgress: true
          - id: tool-web
            name: '@deepseek-ai/dsh-tool-web'
            config:
              fetch: true
              searchTimeoutMs: 60000
          - id: present
            name: '@deepseek-ai/dsh-tool-present'
          - id: tool-office
            name: '@deepseek-ai/dsh-tool-office'
          - id: tool-plugin-manager
            name: '@deepseek-ai/dsh-plugin-manager/tools'
            disabled: !!js "!ctx.get('profileContext')"
          - id: tool-plugin-market
            name: '@deepseek-ai/dsh-plugin-market/tools'
            disabled: true

# 11) Volta o preset padrao para "smart" (era o default em settings.yaml na
#     era 0.1.x). Sessoes novas passam a abrir no Smart Compact; o seletor da
#     GUI continua permitindo trocar por standard/ptc/minimal/cordis.
- id: agent-preset-registry
  config:
    default: smart
