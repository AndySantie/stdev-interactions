STDEVInteraction = {}
local I,D,C = STDEVInteraction,STDEVDetection,STDEVInteractions
local active, pending = nil,nil
local generation=0
local lastRenew=0
local renewing=false
local function release(token)
    if token then pcall(TriggerServerEvent,'stdev-interactions:release',token) end
end
local function canRestore(state,ped)
    return Config.TeleportBackOnStop and D.CanInteract(ped)
        and #(GetEntityCoords(ped)-state.target)<2.0
        and #(state.origin-state.target)<3.5
        and not C.IsBanned(state.origin)
end
function I.IsBusy() return pending~=nil or active~=nil end
function I.IsActive() return active~=nil end
function I.IsEntering() return active~=nil and active.entering==true end

function I.Stop(manual)
    generation=generation+1
    pending=nil
    local state=active
    active=nil
    if not state then return end
    local ped=state.ped
    -- Mesmo se o ped ou uma native desaparecer durante a limpeza, liberar a reserva.
    local ok,err=pcall(function()
        if DoesEntityExist(ped) and ped==PlayerPedId() and not IsPedDeadOrDying(ped,true) then
            if manual and canRestore(state,ped) then
                ClearPedTasksImmediately(ped)
                ClearPedSecondaryTask(ped)
                SetEntityCoordsNoOffset(ped,state.origin.x,state.origin.y,state.origin.z,false,false,false)
                SetEntityHeading(ped,state.oldHeading)
            else
                -- Cancelar uma entrada incompleta sem deixar tarefas pendentes.
                if state.entering and D.CanInteract(ped) then
                    ClearPedTasksImmediately(ped)
                else
                    ClearPedTasks(ped)
                end
                ClearPedSecondaryTask(ped)
            end
        end
    end)
    release(state.token)
    if not ok and Config.DevMode then print('[stdev-interactions] '..tostring(err)) end
    D.Trace('Interação encerrada',state.choice.action.label)
end

local function loadAnim(anim, id)
    if not anim then return true end
    if not DoesAnimDictExist(anim.dict) then return false end
    RequestAnimDict(anim.dict)
    local untilTime=GetGameTimer()+5000
    while generation==id and GetGameTimer()<untilTime and not HasAnimDictLoaded(anim.dict) do Wait(25) end
    return generation==id and HasAnimDictLoaded(anim.dict)
end
local function clean(ped)
    ClearPedEnvDirt(ped)
    ClearPedDamageDecalByZone(ped,10,'ALL')
    ClearPedBloodDamage(ped)
end
local function exactScenario(ped,name)
    local result=Citizen.InvokeNative(0x34D6AC1157C8226C,ped,GetHashKey(name),Citizen.ResultAsInteger())
    return result==true or result==1
end
local function usingScenario(ped, name)
    return exactScenario(ped,name) or (type(IsPedUsingAnyScenario)=='function' and IsPedUsingAnyScenario(ped))
end
local function isPlaying(state)
    local action=state.choice.action
    if action.scenario then return usingScenario(state.ped,action.scenario) end
    local anim=action.animation
    return IsEntityPlayingAnim(state.ped,anim.dict,anim.name,1)
end

-- O original alinha o ped no ponto exato do móvel e inicia o cenário sem navegação.
-- Preservar esse cálculo/offset; para a entrada animada, usar o cenário no próprio lugar.
local function align(state)
    local target=state.target
    SetEntityCoordsNoOffset(state.ped,target.x,target.y,target.z,false,false,false)
    SetEntityHeading(state.ped,state.orientation)
end

local function startDirect(state)
    local ped,action,target=state.ped,state.choice.action,state.target
    align(state)
    if action.scenario then
        TaskStartScenarioAtPosition(ped,GetHashKey(action.scenario),target.x,target.y,
            target.z,state.orientation,-1,false,true)
    else
        local anim=action.animation
        TaskPlayAnim(ped,anim.dict,anim.name,2.0,-2.0,-1,1,1.0,false,false,false,'',false)
    end
end

local function startInPlace(state)
    ClearPedTasksImmediately(state.ped)
    align(state)
    -- TASK_START_SCENARIO_IN_PLACE_HASH: playEnterAnim=true; a orientação já foi aplicada.
    -- Não usa TASK_START_SCENARIO_AT_POSITION com teleport=false (busca de caminho).
    Citizen.InvokeNative(0x524B54361229154F,state.ped,GetHashKey(state.choice.action.scenario),
        -1,true,0,-1.0,false)
end

local function scenarioActive(ped)
    local ok,value=pcall(function()
        return Citizen.InvokeNative(0xAA135F9482C82CC3,ped,0,Citizen.ResultAsInteger())
    end)
    if ok and (value==true or value==1 or value==false or value==0) then
        return value==true or value==1
    end
    return nil
end

local function monitorEntry(state,position,distance,t)
    local elapsed=t-state.started
    local exact=exactScenario(state.ped,state.choice.action.scenario)
    -- Um cenário in-place não precisa deslocar o ped até o móvel. Se sair do
    -- ponto reservado, interromper a tentativa imediatamente.
    local dx,dy=position.x-state.target.x,position.y-state.target.y
    if math.sqrt(dx*dx+dy*dy)>1.0 or distance>1.5 then
        return false,'Deslocamento fora do ponto de entrada'
    end
    local walking=false
    if elapsed>=180 then
        for _,name in ipairs({'IsPedWalking','IsPedRunning','IsPedSprinting'}) do
            local fn=_G[name]
            if type(fn)=='function' then
                local ok,value=pcall(fn,state.ped)
                if ok and (value==true or value==1) then walking=true;break end
            end
        end
    end
    if walking then return false,'Locomoção durante entrada no lugar' end
    if exact then
        local inScenario=scenarioActive(state.ped)
        if inScenario~=false then return true end
        -- O motor pode marcar o hash antes do fim de uma entrada real.
        -- Prazo apenas para a animação já solicitada, nunca para caminhar até o assento.
        local maxActive=math.max(1000,math.min(3000,tonumber(Config.ScenarioEntryActiveTimeoutMs) or 2400))
        if elapsed>=maxActive then return false,'Cenário não concluiu a entrada' end
    else
        local maxStart=math.max(300,math.min(1200,tonumber(Config.ScenarioEntryStartTimeoutMs) or 800))
        if elapsed>=maxStart then return false,'Cenário não iniciou no lugar' end
    end
    return false
end

local function retryDirect(state,reason)
    local current=D.Validate(state.choice,state.ped)
    if not current or #(current.target-state.target)>0.35 then
        I.Stop(false)
        D.Notify('O objeto não está mais ao alcance.')
        return false
    end
    state.entering=false
    state.started=GetGameTimer()
    state.absentSince=nil
    local ok,err=pcall(function()
        ClearPedTasksImmediately(state.ped)
        startDirect(state)
    end)
    if not ok then
        I.Stop(true)
        D.Notify('Não foi possível iniciar a interação.')
        if Config.DevMode then print('[stdev-interactions] '..tostring(err)) end
        return false
    end
    D.Trace('Entrada direta de compatibilidade',state.choice.action.scenario..' | '..(reason or 'Falha nativa'))
    return true
end

function I.Start(choice)
    if I.IsBusy() then return end
    local ped=PlayerPedId()
    D.Trace('Validando escolha',choice.action.label)
    local data=D.Validate(choice,ped)
    if not data then D.Notify('Aproxime-se do objeto para interagir.'); return end
    if type(IsPedUsingAnyScenario)=='function' and IsPedUsingAnyScenario(ped) then
        D.Notify('Encerre a interação atual antes de começar outra.'); return
    end
    generation=generation+1
    local id=generation
    pending={ped=ped,choice=choice}
    local anim=choice.action.animation
    CreateThread(function()
        local reserveToken
        local function finishError(message)
            if anim then pcall(RemoveAnimDict,anim.dict) end
            release(reserveToken)
            if generation==id then pending=nil; if message then D.Notify(message) end end
        end
        local loadedOk,loaded=pcall(loadAnim,anim,id)
        if not loadedOk or not loaded then finishError('Animação indisponível.'); return end
        if generation~=id or ped~=PlayerPedId() then finishError(); return end
        local current=D.Validate(choice,ped)
        if not current then finishError('O objeto não está mais ao alcance.'); return end
        local origin=current.origin
        D.Trace('Solicitando reserva',choice.action.label)
        local ok,response=pcall(function()
            return exports['stdev-core']:AwaitServerCallback('stdev-interactions:claim',5000,{
                rule=choice.rule.id,action=choice.actionId,netId=current.netId,
                model=choice.model,x=origin.x,y=origin.y,z=origin.z,heading=current.heading
            })
        end)
        if ok and type(response)=='table' and response.ok and type(response.token)=='string' then reserveToken=response.token end
        if generation~=id or ped~=PlayerPedId() then finishError(); return end
        if not reserveToken then
            if not ok then D.Trace('Falha callback',tostring(response)) end
            finishError(type(response)=='table' and response.message or 'Servidor não confirmou a interação.'); return
        end
        D.Trace('Reserva confirmada',choice.action.label)
        current=D.Validate(choice,ped)
        if not current or type(response.position)~='table' then finishError('O objeto não está mais ao alcance.'); return end
        local p=response.position
        local function finite(n) return type(n)=='number' and n==n and math.abs(n)<100000 end
        if not finite(p.x) or not finite(p.y) or not finite(p.z)
            or #(current.target-vector3(p.x,p.y,p.z))>0.5 then
            finishError('O objeto mudou de posição.'); return
        end
        local state={ped=ped,choice=choice,origin=GetEntityCoords(ped),oldHeading=GetEntityHeading(ped),
            objectOrigin=current.origin,objectHeading=current.heading,target=current.target,orientation=current.orientation,
            token=reserveToken,started=GetGameTimer(),confirmed=false,absentSince=nil}
        active=state
        pending=nil
        lastRenew=state.started
        state.entering=Config.SmoothScenarioEntry and choice.action.scenario~=nil
        local started,err=pcall(state.entering and startInPlace or startDirect,state)
        if anim then pcall(RemoveAnimDict,anim.dict) end
        if not started and state.entering then
            retryDirect(state)
        elseif started then
            D.Trace(state.entering and 'Entrada animada no lugar' or 'Cenário solicitado',choice.action.scenario or anim.name)
        else
            I.Stop(true)
            D.Notify('Não foi possível iniciar a interação.')
            if Config.DevMode then print('[stdev-interactions] '..tostring(err)) end
        end
    end)
end

function I.Update()
    local ped=PlayerPedId()
    if pending and (pending.ped~=ped or not D.CanInteract(ped)) then I.Stop(false); return end
    local state=active
    if not state then return end
    if state.ped~=ped or not D.CanInteract(ped) then I.Stop(false); return end
    local position=GetEntityCoords(ped)
    local distance=#(position-state.target)
    if distance>2.5 then I.Stop(false); return end
    if state.choice.entity then
        local entity=state.choice.entity
        if not DoesEntityExist(entity) or C.Hash(GetEntityModel(entity))~=state.choice.model
            or #(GetEntityCoords(entity)-state.objectOrigin)>0.45 then I.Stop(false); return end
        local delta=(GetEntityHeading(entity)-state.objectHeading+180)%360-180
        if math.abs(delta)>20 then I.Stop(false); return end
    end
    local t=GetGameTimer()
    local checked,playing
    if state.entering then
        local reason
        checked,playing,reason=pcall(monitorEntry,state,position,distance,t)
        if not checked then
            if Config.DevMode then print('[stdev-interactions] '..tostring(playing)) end
            if not retryDirect(state,'Falha na verificação da entrada') then return end
            playing=false
        elseif playing then
            state.entering=false
        elseif reason then
            if not retryDirect(state,reason) then return end
            playing=false
        end
    else
        checked,playing=pcall(isPlaying,state)
        if not checked then
            I.Stop(true);D.Notify('Falha ao verificar a animação. Consulte F8.');
            if Config.DevMode then print('[stdev-interactions] '..tostring(playing)) end
            return
        end
    end
    if playing then
        state.absentSince=nil
        if not state.confirmed then
            state.confirmed=true
            D.Trace('Animação confirmada',state.choice.action.label)
            -- Apenas no primeiro início confirmado. Trocar de ação no mesmo lugar
            -- não recentraliza a câmera nem desfaz a visão escolhida pelo jogador.
            if not state.cameraFramed then
                state.cameraFramed=true
                -- Módulo opcional: inclusive erros inesperados ficam isolados da animação.
                if STDEVSeatCamera then
                    local initialChoice=state.choice
                    pcall(STDEVSeatCamera.Frame,state.ped,initialChoice,function()
                        return active==state and state.choice==initialChoice and state.confirmed
                            and not state.absentSince and D.CanInteract(state.ped)
                    end)
                end
            end
            if state.choice.rule.effect=='clean' then
                -- Limpeza visual somente após animação confirmada; não altera vida, itens ou status.
                local ok=pcall(clean,ped)
                if not ok and Config.DevMode then print('[stdev-interactions] Limpeza visual indisponível.') end
            end
        end
    elseif state.confirmed then
        state.absentSince=state.absentSince or t
        if t-state.absentSince>1000 then I.Stop(false); return end
    elseif not state.entering and t-state.started>4500 then
        I.Stop(true)
        D.Notify('Esta animação não iniciou. Tente outra opção.')
        return
    end
    if t-lastRenew>=5000 and not renewing then
        lastRenew=t
        renewing=true
        CreateThread(function()
            local ok,result=pcall(function()
                return exports['stdev-core']:AwaitServerCallback('stdev-interactions:renew',3500,state.token)
            end)
            renewing=false
            if active==state and (not ok or result~=true) then
                I.Stop(false)
                D.Notify('A reserva do lugar foi encerrada.')
            end
        end)
    end
end

-- Alternar a ação no mesmo assento sem se levantar nem criar outra reserva.
local changing=false
function I.CanChange(choice)
    local state=active
    return state~=nil and not state.entering and not changing and state.ped==PlayerPedId()
        and state.choice.entity==choice.entity and state.choice.model==choice.model
        and state.choice.rule.id==choice.rule.id and D.CanInteract(state.ped)
        and C.Compatible(choice.action,state.ped)
        and #(GetEntityCoords(state.ped)-state.target)<2.5
        and (not choice.entity or (DoesEntityExist(choice.entity)
            and C.Hash(GetEntityModel(choice.entity))==choice.model
            and #(GetEntityCoords(choice.entity)-state.objectOrigin)<0.45))
end
function I.Change(choice)
    if not I.CanChange(choice) then return end
    local state, id=active,generation
    if state.choice.actionId==choice.actionId then return end
    changing=true
    local anim=choice.action.animation
    CreateThread(function()
        local loadedOk,loaded=pcall(loadAnim,anim,id)
        changing=false
        if not loadedOk or not loaded or active~=state or generation~=id or not I.CanChange(choice) then
            if anim then pcall(RemoveAnimDict,anim.dict) end
            return
        end
        local ped=state.ped
        local target=state.target
        state.choice=choice
        state.started=GetGameTimer()
        state.confirmed=false
        state.absentSince=nil
        local heading=(state.objectHeading+choice.rule.heading)%360
        if not choice.rule.objects then heading=choice.rule.heading%360 end
        local ok=pcall(function()
            ClearPedTasksImmediately(ped)
            SetEntityCoordsNoOffset(ped,target.x,target.y,target.z,false,false,false)
            SetEntityHeading(ped,heading)
            if choice.action.scenario then
                TaskStartScenarioAtPosition(ped,GetHashKey(choice.action.scenario),target.x,target.y,target.z,
                    heading,-1,false,true)
            else
                TaskPlayAnim(ped,anim.dict,anim.name,2.0,-2.0,-1,1,1.0,false,false,false,'',false)
            end
        end)
        if anim then pcall(RemoveAnimDict,anim.dict) end
        if not ok then I.Stop(false);D.Notify('Não foi possível trocar a interação.') end
    end)
end
