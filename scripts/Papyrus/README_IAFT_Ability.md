# IAFT — ESP + SkyPatcher — Ability para seguidores e conjurações (protótipo)

## Objetivo

- O jogador fica invisível por uma magia reconhecida pelo SkyPatcher.
- Seguidores aliados, invocações do jogador, invocações dos seguidores e reanimados comandados por eles recebem a **Ability** `IAFT_FollowerInvisibilitySpell`.
- A Ability não possui duração própria: permanece até o script removê-la quando a invisibilidade do jogador termina.
- Novos aliados que surgirem durante a invisibilidade são identificados no monitoramento periódico.
- Invocações de inimigos não recebem a Ability, pois o script verifica `GetCommandingActor`.
- **Nenhuma DLL própria do IAFT** é necessária. A instalação ainda depende das DLLs externas do SkyPatcher e do powerofthree's Papyrus Extender.

## Dependências

1. SKSE compatível com o Skyrim.
2. SkyPatcher.
3. **powerofthree's Papyrus Extender** (adicionado ao requisito para identificar comandantes e consultar atores processados).
4. Ferramentas do Creation Kit (Papyrus Compiler) para compilar o arquivo `scripts/Papyrus/Source/IAFT_InvisibilitySync.psc`.
5. **Fontes Papyrus** do jogo/SKSE e `PO3_SKSEFunctions.psc` disponíveis ao compilador.

## Alterações do ESP

- Mantido o nome `InvisibilityAffectsFollowersToo_Jakemessi.esp` e os FormIDs antigos.
- `MGEF 0x806`: efeito controlador, com script `IAFT_InvisibilitySync`, sem as duas condições antigas que impediam o alvo de ser o jogador.
- Novo `MGEF 0x807`: efeito de invisibilidade em modo Constant Effect, `Archetype=Invisibility`, `Primary AV=Invisibility`.
- `SPEL IAFT_FollowerInvisibilitySpell`: alterado para `Ability` com efeito constante, `EFIT Duration=0`, usando o novo MGEF.
- O SkyPatcher injeta o controlador nas magias com o efeito padrão de invisibilidade. Foi ampliada a duração *do controlador* para 86400 s; o script deve terminá-lo mais cedo quando o jogador deixar de estar invisível. A Ability continua com duração zero.

## Como compilar

Na raiz do repositório, execute `scripts\Papyrus\Compilar_IAFT_Papyrus.bat` ou `powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\scripts\Papyrus\Compilar_Papyrus_IAFT.ps1"`. O PEX é gerado diretamente em `Nexus/Invisibility affects followers too/SkyPatcher/Scripts/IAFT_InvisibilitySync.pex`. O compilador inclui as fontes vanilla do MO2 por padrão. Para atualizar o mod de testes, execute `scripts\mover.bat`.

Se o compilador não estiver instalado ou faltar o `.psc` do PO3, o script interromperá com orientação. **Um `.psc` sozinho não funciona dentro do jogo.**

## Onde instalar, APÓS compilar

- `InvisibilityAffectsFollowersToo_Jakemessi.esp` → `Data/`
- `Scripts/IAFT_InvisibilitySync.pex` → `Data/Scripts/`
- `SKSE/Plugins/SkyPatcher/spell/zz_InvisibilityAffectsFollowersToo/IAFT_Spell.ini` → mesma pasta em `Data/`

Em um gerenciador de mods, instale a opção ESP + SkyPatcher; a DLL própria do IAFT é opcional e **não é necessária para este teste**. **Não use o `.pex` antigo** com o novo ESP.

## Limitações desta primeira implementação

- O SkyPatcher, neste pacote, intercepta **magias** com o MGEF padrão `Skyrim.esm|0001EA6A`. Invisibilidade exclusivamente obtida por poções/outros efeitos não está garantida.
- O monitor consulta atores em **high process**; atores distantes/fora da área podem ser processados apenas ao carregar.
- Vários controladores simultâneos (magias de invisibilidade sobrepostas) podem ocasionar reaplicação momentânea.
- O array de controle suporta até 128 atores afetados por instância.
- Dependendo do runtime e das flags dos efeitos, será necessário verificar `Cast Type`/`Magic Effect` no SSEEdit; o ESP foi validado pela estrutura binária, **não** pelo Creation Kit ou executado no jogo.
