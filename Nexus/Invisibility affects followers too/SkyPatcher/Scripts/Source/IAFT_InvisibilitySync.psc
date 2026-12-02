Scriptname IAFT_InvisibilitySync extends ActiveMagicEffect

; Ability constante aplicada aos seguidores, conjuracoes e mortos reanimados aliados.
Spell Property FollowerInvisibilitySpell Auto

Actor PlayerRef
Actor[] AtoresAlterados
Int QuantidadeAlterados = 0
Bool Encerrado = False

; Inicia o monitor apenas quando o efeito foi aplicado ao jogador.
Event OnEffectStart(Actor akTarget, Actor akCaster)
    PlayerRef = Game.GetPlayer()
    If PlayerRef == None || akTarget != PlayerRef || FollowerInvisibilitySpell == None
        Dispel()
        Return
    EndIf

    AtoresAlterados = New Actor[128]
    QuantidadeAlterados = 0
    Encerrado = False
    RegisterForSingleUpdate(0.5)
EndEvent

; Verifica a cada segundo se o jogador segue invisivel e sincroniza aliados.
Event OnUpdate()
    If Encerrado
        Return
    EndIf

    If PlayerRef == None || PlayerRef.GetActorValue("Invisibility") <= 0.0
        Encerrar()
        Return
    EndIf

    SincronizarAliados()
    RegisterForSingleUpdate(1.0)
EndEvent

; Identifica somente aliados do jogador e invocacoes com comandante aliado.
Bool Function EAliado(Actor alvo)
    If alvo == None || alvo == PlayerRef || alvo.IsDead()
        Return False
    EndIf

    If alvo.IsPlayerTeammate()
        Return True
    EndIf

    If alvo.IsCommandedActor()
        Actor dono = PO3_SKSEFunctions.GetCommandingActor(alvo)
        If dono == PlayerRef
            Return True
        EndIf
        If dono != None && dono.IsPlayerTeammate()
            Return True
        EndIf
    EndIf

    Return False
EndFunction

; Aplica a Ability apenas uma vez por ator, evitando acumular efeitos.
Function AplicarNoAtor(Actor alvo)
    If !EAliado(alvo) || QuantidadeAlterados >= AtoresAlterados.Length
        Return
    EndIf

    Int i = 0
    While i < QuantidadeAlterados
        If AtoresAlterados[i] == alvo
            Return
        EndIf
        i += 1
    EndWhile

    If !alvo.HasSpell(FollowerInvisibilitySpell)
        If alvo.AddSpell(FollowerInvisibilitySpell, False)
            AtoresAlterados[QuantidadeAlterados] = alvo
            QuantidadeAlterados += 1
        EndIf
    EndIf
EndFunction

; Remove a Ability de quem deixou de ser aliado e adiciona aos novos aliados.
Function SincronizarAliados()
    Int i = 0
    While i < QuantidadeAlterados
        Actor alvo = AtoresAlterados[i]
        If !EAliado(alvo)
            If alvo != None
                alvo.RemoveSpell(FollowerInvisibilitySpell)
            EndIf
            QuantidadeAlterados -= 1
            AtoresAlterados[i] = AtoresAlterados[QuantidadeAlterados]
            AtoresAlterados[QuantidadeAlterados] = None
        Else
            i += 1
        EndIf
    EndWhile

    ; High process: seguidores e invocacoes carregados na area do jogador.
    Actor[] proximos = PO3_SKSEFunctions.GetActorsByProcessingLevel(0)
    i = 0
    While proximos != None && i < proximos.Length
        AplicarNoAtor(proximos[i])
        i += 1
    EndWhile
EndFunction

; Retira os efeitos registrados pelo controlador quando a invisibilidade termina.
Function Limpar()
    If AtoresAlterados == None
        Return
    EndIf

    Int i = 0
    While i < QuantidadeAlterados
        If AtoresAlterados[i] != None
            AtoresAlterados[i].RemoveSpell(FollowerInvisibilitySpell)
            AtoresAlterados[i] = None
        EndIf
        i += 1
    EndWhile
    QuantidadeAlterados = 0
EndFunction

; Cancela o monitor e remove a Ability ao final da invisibilidade.
Function Encerrar()
    If Encerrado
        Return
    EndIf
    Encerrado = True
    UnregisterForUpdate()
    Limpar()
    Dispel()
EndFunction

Event OnEffectFinish(Actor akTarget, Actor akCaster)
    Encerrado = True
    UnregisterForUpdate()
    Limpar()
EndEvent
