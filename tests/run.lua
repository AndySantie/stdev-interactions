-- Simulação Lua: sem o motor RedM. Execute na raiz do recurso (lua 5.4 ou texlua).
local passed=0
local function check(name,condition)
    assert(condition,name)
    passed=passed+1
    print('[OK] '..name)
end
local V={}
V.__index=V
function vector3(x,y,z) return setmetatable({x=x,y=y,z=z},V) end
function V.__sub(a,b) return vector3(a.x-b.x,a.y-b.y,a.z-b.z) end
function V.__len(a) return math.sqrt(a.x*a.x+a.y*a.y+a.z*a.z) end
function GetHashKey(value)
    local h=0
    for i=1,#value do
        h=(h+value:lower():byte(i))&0xffffffff
        h=(h+(h<<10))&0xffffffff
        h=h~(h>>6)
    end
    h=(h+(h<<3))&0xffffffff
    h=h~(h>>11)
    return (h+(h<<15))&0xffffffff
end
function IsPedHuman() return true end
function IsPedMale() return true end
Citizen={InvokeNative=function()return 0 end,ResultAsInteger=function()return 0 end}
for _,file in ipairs({'settings','translation','common','interactions','extra_props','catalog'}) do dofile('shared/'..file..'.lua') end
local C=STDEVInteractions
local ruleCount,actionCount=#C.rules,0
local unique={}
for _, model in ipairs(C.modelList) do check('Modelo único: '..model,not unique[model]);unique[model]=true end
for _,r in ipairs(C.rules) do
    assert(type(r.radius)=='number' and r.radius>0 and #r.actions>0)
    for _,a in ipairs(r.actions) do
        actionCount=actionCount+1;assert(type(a.label)=='string' and #a.label>0)
        assert((a.scenario and not a.animation) or (a.animation and not a.scenario))
    end
end
check('Catálogo fixo: 9 banhos por coordenadas',#C.locations==9)
check('Beliche oferece duas posições',#C.models[C.Hash('p_bedbunk03x')].rules==2)
check('Nome nativo corrigido p_chair_10x',unique.p_chair_10x)
check('Modelos novos incluídos',unique.p_stool16x and unique.p_bedking01x and unique.p_bath02bx)
local function findRule(name,label)
    for _,r in ipairs(C.models[C.Hash(name)].rules) do
        if (r.label or 'default')==label then return r end
    end
end
local bench=findRule('p_bench06x','left')
local other=findRule('p_bench06x','right')
check('Dois assentos no banco',bench and other)
local pos,h=C.Transform(bench,vector3(10,20,30),90)
check('Rotação do offset no mundo',math.abs(pos.x-10)<0.001 and math.abs(pos.y-20.5)<0.001 and h==270)

local coords,buckets,characters,connected={}, {}, {}, {}
local entities={}
local clock=1000
for i=1,4 do coords[i]=vector3(10,20,30);buckets[i]=0;characters[i]='char'..i;connected[i]=true end
buckets[4]=1
function GetGameTimer() return clock end
function GetCurrentResourceName() return 'stdev-interactions' end
function GetPlayerName(src) return connected[src] and 'player' end
function GetPlayerPed(src) return connected[src] and src or 0 end
function DoesEntityExist(e) return coords[e]~=nil or entities[e]~=nil end
function GetEntityHealth(e) return 100 end
function GetEntityCoords(e) return coords[e] or entities[e].pos end
function GetPlayerRoutingBucket(src) return buckets[src] end
function GetEntityRoutingBucket(e) return entities[e].bucket end
function GetEntityHeading(e) return entities[e].heading end
function GetEntityType(e) return entities[e] and 3 or 1 end
function GetEntityModel(e) return entities[e].model end
function NetworkGetEntityFromNetworkId(id) return entities[id] and id or 0 end
local callbacks, events, threads={}, {}, {}
exports={['stdev-core']={
    RegisterResource=function(_,version) return version=='1.1.0-beta.13' end,
    RegisterServerCallback=function(_,name,cb) callbacks[name]=cb;return true end,
    GetCharacterId=function(_,src) return characters[src] end
}}
function RegisterNetEvent(name,fn) events[name]=fn end
function AddEventHandler(name,fn) events[name]=fn end
function CreateThread(fn) threads[#threads+1]=fn end
function Wait() end
dofile('server/config.lua')
dofile('server/main.lua')
threads[1]()
local function req(rule,extra)
    local r={rule=rule.id,action=1,netId=0,model=C.Hash('p_bench06x'),x=10,y=20,z=30,heading=0}
    for k,v in pairs(extra or {}) do r[k]=v end
    return r
end
local function call(name,src,arg)
    local result
    callbacks['stdev-interactions:'..name](src,function(r)result=r end,arg)
    return result
end
local function claim(src,r) clock=clock+700;return call('claim',src,r) end
local first=claim(1,req(bench))
check('Reserva válida',first.ok and first.token)
check('Dois jogadores não ocupam o mesmo assento',not claim(2,req(bench)).ok)
local second=claim(2,req(other))
check('Assentos diferentes podem ser usados ao mesmo tempo',second.ok)
check('Uma reserva por jogador',not claim(1,req(other)).ok)
local isolated=claim(4,req(bench))
check('Routing buckets isolados',isolated.ok)
source=2;events['stdev-interactions:release'](first.token)
check('Outro jogador não consegue liberar reserva alheia',not claim(3,req(bench)).ok)
source=1;events['stdev-interactions:release'](first.token)
local third=claim(3,req(bench))
check('Liberação do próprio assento',third.ok)
check('Token inválido não renova reserva',call('renew',3,'errado')==false)
check('Token correto renova reserva',call('renew',3,third.token)==true)
check('Identidade alterada invalida reserva',(function()characters[3]='other';return call('renew',3,third.token)==false end)())
check('Ação fora da whitelist bloqueada',not claim(1,req(bench,{action=999})).ok)
check('Modelo fora da whitelist bloqueado',not claim(1,req(bench,{model=123})).ok)
check('Coordenadas infinitas bloqueadas',not claim(1,req(bench,{x=math.huge})).ok)
check('Coordenadas NaN bloqueadas',not claim(1,req(bench,{x=0/0})).ok)
check('Posição distante bloqueada',not claim(1,req(bench,{x=1000})).ok)
check('NetID inexistente bloqueado',not claim(1,req(bench,{netId=99})).ok)
entities[100]={pos=vector3(10,20,30),heading=0,bucket=0,model=C.Hash('p_bench06x')}
local networked=claim(1,req(bench,{netId=100,x=1000,y=1000,z=1000,heading=360}))
check('Entidade em rede usa posição obtida pelo servidor',networked.ok and networked.position.x<11)
entities[100].pos=vector3(12,20,30)
check('Prop de rede movido invalida reserva',call('renew',1,networked.token)==false)
clock=clock+ServerConfig.LeaseMs+1
check('Lease expirada liberada',claim(1,req(bench)).ok)
source=1;events.playerDropped()
check('Desconexão libera reserva',claim(3,req(bench)).ok)
characters[2]=nil
local originalExists=DoesEntityExist
function DoesEntityExist(e) return e~=2 and originalExists(e) end
function GetEntityHealth(e) return 0 end
local noCharacter=claim(2,req(other))
check('Ped sincronizado sem ID de personagem pode sentar (cosmético)',noCharacter.ok)
check('Saúde/DoesEntityExist do ped no servidor não impedem renovação',call('renew',2,noCharacter.token)==true)
source=2;events.playerDropped()
connected[2]=false
check('Jogador desconectado é bloqueado',claim(2,req(other)).message=='Jogador não está conectado.')
connected[2]=true
local oldCoords=coords[2];coords[2]=vector3(0,0,0)
check('Ped sem posição sincronizada é bloqueado',claim(2,req(other)).message=='Posição do personagem ainda não sincronizada.')
coords[2]=oldCoords
DoesEntityExist=originalExists
-- Auditoria da versão pública: geometria de rede e falhas de sincronização.
for src=1,4 do source=src;events.playerDropped() end
coords[1]=vector3(10,20,30)
entities[100].pos=vector3(10,20,30)
entities[100].heading=0/0
check('Heading não finito da entidade de rede recusa reserva',not claim(1,req(bench,{netId=100})).ok)
entities[100].heading=0
entities[100].pos=vector3(math.huge,20,30)
check('Coordenadas não finitas da entidade de rede recusam reserva',not claim(1,req(bench,{netId=100})).ok)
entities[100].pos=vector3(10,20,30)
local realHeading=GetEntityHeading
function GetEntityHeading(e) if e==100 then error('entidade removida') end;return realHeading(e) end
check('Falha de native na entidade não quebra callback',not claim(1,req(bench,{netId=100})).ok)
GetEntityHeading=realHeading
local rotated=claim(1,req(bench,{netId=100}))
check('Entidade de rede válida continua permitida',rotated.ok)
entities[100].heading=45
check('Rotação de entidade invalida assento reservado',call('renew',1,rotated.token)==false)
entities[100].heading=0
local areas=Config.BannedAreas
Config.BannedAreas={{coords=vector3(10,20,30),radius=0.05}}
coords[1]=vector3(10,20,30.2)
check('Origem estática bloqueada mesmo se jogador e assento estiverem fora',not claim(1,req(bench)).ok)
check('Origem em rede bloqueada mesmo se jogador e assento estiverem fora',not claim(1,req(bench,{netId=100})).ok)
Config.BannedAreas=areas
coords[1]=vector3(10,20,30)
local restartLease=claim(1,req(bench))
check('Reserva antes de reiniciar Core',restartLease.ok)
events.onResourceStop('stdev-core')
check('Parada do Core invalida todas as reservas',not call('renew',1,restartLease.token))
check('Parada do Core recusa novos pedidos',not claim(1,req(bench)).ok)
events.onResourceStart('stdev-core')
threads[#threads]()
check('Retomada do Core permite novas reservas',claim(1,req(bench)).ok)
check('Cooldown limita chamadas consecutivas',call('claim',1,req(bench)).message=='Aguarde um instante antes de tentar novamente.')
for src=1,4 do source=src;events.playerDropped() end
print(('RESULTADO: %d testes aprovados; %d modelos, %d regras, %d ações cadastradas; %d locais fixos.'):format(passed,#C.modelList,ruleCount,actionCount,#C.locations))

-- Target + cliente real: o motor e o transporte Core são simulados, não I.Start.
-- O teste atravessa o seletor, autorização do servidor e chamada de animação.
function GetResourceState() return 'started' end
function PlayerPedId() return 1 end
function IsPedDeadOrDying() return false end
function IsPedInCombat() return false end
function NetworkGetEntityIsNetworked() return false end
local registrations,zones,removed={}, {},0
exports.ox_target={
    addModel=function(_,models,options) registrations[#registrations+1]={models=models,options=options} end,
    addSphereZone=function(_,zone) zones[#zones+1]=zone;return #zones end,
    removeModel=function() removed=removed+1 end,
    removeZone=function() removed=removed+1 end
}
for src=1,4 do source=src;events.playerDropped() end
characters[2]='char2'
local notifications,taskCalls={},{}
exports['stdev-core'].Notify=function(_,msg) notifications[#notifications+1]=msg end
local allowCallback=true
exports['stdev-core'].AwaitServerCallback=function(_,name,timeout,arg)
    if not allowCallback then return nil end
    clock=clock+700
    return call(name:match('([^:]+)$'),1,arg)
end
local playingScenario,playingAnim
local cameraCalls={}
local gameplayCam=true
local firstPerson=false
local pauseMenu=false
local freeAiming=false
local failCamera=false
local cameraHeading,cameraPitch=10.0,-65.0
local lookInput,disabledLookInput=0,0
local cameraClockStep=16
local onCameraWait
local cameraReadFailure=false
Citizen.ResultAsFloat=function() return 0.0 end
function GetControlNormal(_,hash) return hash==0xA987235F and lookInput or 0 end
function GetDisabledControlNormal(_,hash) return hash==0xD2047988 and disabledLookInput or 0 end
function Wait(ms)
    clock=clock+(ms==0 and cameraClockStep or ms)
    if onCameraWait then onCameraWait() end
end
function IsPauseMenuActive() return pauseMenu end
function PlayerId() return 0 end
function IsPlayerFreeAiming() return freeAiming end

function CreateThread(fn) fn() end
function GetEntityHeading(e) return entities[e] and entities[e].heading or 0 end
local warpCount=0
local delayEntry=false
local failSmooth=false
local scenarioActiveOverride=nil
local movingSpeed=0
local walking=false
local immediateClears=0
function GetEntitySpeed() return movingSpeed end
function IsPedWalking() return walking end
function SetEntityCoordsNoOffset(ped,x,y,z) warpCount=warpCount+1;coords[ped]=vector3(x,y,z) end
local lastHeading
function SetEntityHeading(_,heading) lastHeading=heading end
function TaskStartScenarioAtPosition(ped,hash,x,y,z,heading,duration,sitting,teleport)
    taskCalls[#taskCalls+1]={hash=hash,position=vector3(x,y,z),heading=heading,sitting=sitting,teleport=teleport}
    playingScenario=hash
    playingAnim=nil
end
function TaskPlayAnim(ped,dict,name) taskCalls[#taskCalls+1]={anim=name};playingAnim=name;playingScenario=nil end
function DoesAnimDictExist() return true end
function RequestAnimDict() end
function HasAnimDictLoaded() return true end
function RemoveAnimDict() end
function IsEntityPlayingAnim(_,_,name) return playingAnim==name end
function IsPedUsingAnyScenario() return playingScenario~=nil end
function ClearPedTasks() playingScenario=nil;playingAnim=nil;movingSpeed=0;walking=false end
function ClearPedTasksImmediately() immediateClears=immediateClears+1;ClearPedTasks() end
function ClearPedSecondaryTask() end
function ClearPedEnvDirt() end
function ClearPedDamageDecalByZone() end
function ClearPedBloodDamage() end
Citizen.InvokeNative=function(native,ped,hash,duration,entry,conditional,heading,p6)
    if native==0x8660EA714834E412 then return gameplayCam and 1 or 0 end
    if native==0xA24C1D341C6E0D53 then return firstPerson and 1 or 0 end
    if native==0xC4ABF536048998AA then return cameraReadFailure and 0/0 or cameraHeading end
    if native==0x99AADEBBA803F827 then return cameraPitch end
    if native==0x5D1EB123EAC5D071 or native==0xFB760AF4F537B8BF then
        if failCamera then error('câmera não suportada pelo artifact') end
        cameraCalls[#cameraCalls+1]={native=native,value=ped,scale=hash,time=clock}
        if native==0x5D1EB123EAC5D071 then cameraHeading=ped else cameraPitch=ped end
        return
    end
    if native==0x524B54361229154F then
        taskCalls[#taskCalls+1]={hash=hash,position=coords[ped],inPlace=true,entry=entry,heading=heading,
            duration=duration,conditional=conditional}
        if failSmooth then error('native sem suporte') end
        if delayEntry then playingScenario=nil else playingScenario=hash end
        playingAnim=nil
        return
    end
    if native==0x34D6AC1157C8226C then return playingScenario==hash and 1 or 0 end
    if native==0xAA135F9482C82CC3 then
        if scenarioActiveOverride~=nil then return scenarioActiveOverride and 1 or 0 end
        return playingScenario~=nil and 1 or 0
    end
    return 0
end
function TriggerServerEvent(event,token)
    source=1
    if events[event] then events[event](token) end
end
dofile('client/detection.lua')
dofile('client/camera.lua')
dofile('client/interaction.lua')
dofile('client/target.lua')
STDEVTarget.Register()
local I,D=STDEVInteraction,STDEVDetection
check('Target registra 9 zonas',#zones==9)
local registeredCount=0
local allNames={}
local targetOptions
for _,g in ipairs(registrations) do
    registeredCount=registeredCount+#g.models
    for _,o in ipairs(g.options) do
        assert(not allNames[o.name],o.name);allNames[o.name]=true
        assert(type(o.canInteract)=='function')
        assert(type(o.onSelect)=='function' and type(o.action)=='function')
        assert(o.event=='stdev-interactions:targetSelect')
        assert(not o.openMenu and not o.menuName)
    end
    for _,model in ipairs(g.models) do if model=='p_chair02x' then targetOptions=g.options end end
end
check('Todos os modelos registrados no ALT',registeredCount==#C.modelList)
check('Toda opção tem execução direta (sem openMenu/menuName)',next(allNames)~=nil)
entities[200]={pos=vector3(10,20,30),heading=0,bucket=0,model=C.Hash('p_chair02x')}
coords[1]=vector3(10,20,30)
local sit,guitar,category,back,drinks
for _,o in ipairs(targetOptions) do
    if o.label=='Sentar' then sit=o end
    if o.label=='Tocar violão' then guitar=o end
    if o.label=='Instrumentos' then category=o end
    if o.label=='Voltar' then back=o end
    if o.label=='Beber e fumar' then drinks=o end
end
check('Sentar é uma ação real, não categoria',sit and sit.canInteract(200) and targetOptions[1]==sit)
local function visibleCount(entity)
    local n=0
    for _,o in ipairs(targetOptions) do if o.canInteract(entity) then n=n+1 end end
    return n
end
check('Cadeira comum: três opções no menu inicial',visibleCount(200)==3 and category.canInteract(200) and drinks.canInteract(200))
check('Instrumento oculto até abrir categoria',guitar and not guitar.canInteract(200))
category.onSelect({entity=200})
check('Categoria exibe instrumentos e Voltar, sem opções de raiz',guitar.canInteract(200) and back.canInteract(200) and not sit.canInteract(200))
entities[201]={pos=vector3(10,20,30),heading=0,bucket=0,model=C.Hash('p_chair02x')}
check('Categoria não afeta outra cadeira',sit.canInteract(201) and not guitar.canInteract(201))
back.onSelect({entity=200})
check('Voltar restaura raiz',sit.canInteract(200) and not guitar.canInteract(200))
category.onSelect({entity=200})
clock=clock+Config.CategoryTimeoutMs+1
check('Categoria expira',sit.canInteract(200) and not guitar.canInteract(200))
sit.onSelect({entity=200})
check('onSelect -> claim -> native de cenário',I.IsActive() and #taskCalls==1 and taskCalls[1].hash==GetHashKey('MP_LOBBY_PROP_HUMAN_SEAT_CHAIR'))
check('Entrada usa alinhamento original e animação in-place no mesmo clique',taskCalls[1].inPlace and taskCalls[1].entry==true and taskCalls[1].duration==-1 and warpCount==1)
check('Câmera não é alterada antes da confirmação',#cameraCalls==0)

I.Update()
clock=clock+400;I.Update()
check('Confirmação da execução pelo cliente',D.Diagnostic().phase=='Animação confirmada')
check('Câmera começa próxima ao ângulo anterior, sem corte',#cameraCalls>4
    and math.abs(cameraCalls[1].value-10.0)<0.2 and math.abs(cameraCalls[2].value+65.0)<0.2)
check('Câmera termina no mesmo enquadramento configurado',cameraHeading==165.0 and cameraPitch==-4.0
    and cameraCalls[#cameraCalls-1].native==0x5D1EB123EAC5D071 and cameraCalls[#cameraCalls-1].scale==1.0
    and cameraCalls[#cameraCalls].native==0xFB760AF4F537B8BF and cameraCalls[#cameraCalls].scale==1.0)
check('Transição progride pelo tempo configurado e suaviza início/fim',
    math.abs(cameraCalls[#cameraCalls].time-cameraCalls[1].time-Config.SeatCamera.TransitionMs)<32
    and math.abs(cameraCalls[3].value-cameraCalls[1].value)<0.5
    and math.abs(cameraCalls[#cameraCalls-1].value-cameraCalls[#cameraCalls-3].value)<0.5)
local firstCameraCount=#cameraCalls
I.Update()
check('Câmera não é forçada nos ticks seguintes',#cameraCalls==firstCameraCount)

category.onSelect({entity=200})
guitar.onSelect({entity=200})
check('Trocar instrumento no mesmo assento',I.IsActive() and #taskCalls==2 and taskCalls[2].hash==GetHashKey('PROP_HUMAN_SEAT_CHAIR_GUITAR'))
I.Update()
check('Troca de ação não desfaz a visão que o jogador escolheu',#cameraCalls==firstCameraCount)

I.Stop(true)
check('Levantar encerra sessão e cenário',not I.IsBusy() and playingScenario==nil)
check('Levantar não altera a câmera nativa nem deixa câmera de script',#cameraCalls==firstCameraCount)

clock=clock+700
sit.action(200)
check('Callback legado action(handle) inicia cenário',I.IsActive() and #taskCalls==3)
I.Stop(true)
clock=clock+700
category.action(200)
events['stdev-interactions:targetSelect']({name=guitar.name,entity=200})
check('Fallback event aciona instrumento',I.IsActive() and #taskCalls==4)
I.Stop(true)
clock=clock+700
allowCallback=false
sit.onSelect({entity=200})
check('Falha de reserva não inicia animação nem prende interação',not I.IsBusy() and #taskCalls==4 and #notifications>0)
allowCallback=true
coords[1]=vector3(100,20,30)
check('Target não mostra ação para objeto distante',not sit.canInteract(200))
sit.action(200)
check('Clique atrasado não inicia movimento fora do alcance',#taskCalls==4)
local firstZone=zones[1]
coords[1]=firstZone.coords
clock=clock+700
firstZone.options[1].onSelect({})
check('Zona fixa inicia ação sem entity',I.IsActive() and #taskCalls==5)
I.Stop(true)
-- Regressão beta.6: a entrada não depende de navegação. O ped é alinhado antes
-- da chamada de cenário no lugar; a chamada original é preservada como alternativa.
local initial=vector3(8.7,20,30)
coords[1]=initial
delayEntry=true
clock=clock+700
local beforeWarps,beforeTasks=warpCount,#taskCalls
sit.onSelect({entity=200})
local target=taskCalls[#taskCalls].position
check('Posicionamento exato imediato antes da entrada animada',I.IsActive() and warpCount==beforeWarps+1 and #taskCalls==beforeTasks+1 and taskCalls[#taskCalls].inPlace and math.abs(target.x-10)<0.001)
clock=clock+250;I.Update()
check('Tempo curto de início não dispara alternativa prematura',I.IsEntering() and #taskCalls==beforeTasks+1)
playingScenario=taskCalls[#taskCalls].hash
scenarioActiveOverride=false
clock=clock+350;I.Update()
check('Entrada real em execução tem tempo para completar',I.IsEntering() and #taskCalls==beforeTasks+1)
scenarioActiveOverride=true
clock=clock+450;I.Update()
check('Animação no lugar concluída sem segunda tentativa',I.IsActive() and not I.IsEntering() and D.Diagnostic().phase=='Animação confirmada' and warpCount==beforeWarps+1)
I.Stop(true)
scenarioActiveOverride=nil
coords[1]=initial
clock=clock+700
beforeWarps,beforeTasks=warpCount,#taskCalls
sit.onSelect({entity=200})
clock=clock+Config.ScenarioEntryStartTimeoutMs+1;I.Update()
check('Falha de início usa original rapidamente, uma única vez',I.IsActive() and #taskCalls==beforeTasks+2 and taskCalls[#taskCalls].teleport==true and warpCount==beforeWarps+2)
I.Update()
check('Método original confirma animação e preserva reserva',I.IsActive() and D.Diagnostic().phase=='Animação confirmada')
clock=clock+5000;I.Update()
check('Método original não se repete',#taskCalls==beforeTasks+2)
I.Stop(true)
coords[1]=initial
clock=clock+700
beforeWarps,beforeTasks=warpCount,#taskCalls
sit.onSelect({entity=200})
I.Stop(true)
clock=clock+5000;I.Update()
check('Cancelar entrada retorna à origem sem reexecutar cenário',not I.IsBusy() and #(coords[1]-initial)<0.001 and #taskCalls==beforeTasks+1)
coords[1]=initial
clock=clock+700
beforeWarps,beforeTasks=warpCount,#taskCalls
sit.onSelect({entity=200})
coords[1]=vector3(100,20,30)
clock=clock+1000;I.Update()
check('Sair do alcance não autoriza nova tentativa',not I.IsBusy() and #taskCalls==beforeTasks+1 and warpCount==beforeWarps+1)
coords[1]=initial
clock=clock+700
beforeWarps,beforeTasks=warpCount,#taskCalls
sit.onSelect({entity=200})
entities[200].pos=vector3(30,20,30)
clock=clock+1000;I.Update()
check('Prop movido durante entrada cancela sem nova tentativa',not I.IsBusy() and #taskCalls==beforeTasks+1 and warpCount==beforeWarps+1)
entities[200].pos=vector3(10,20,30)
coords[1]=initial
clock=clock+700
failSmooth=true
beforeWarps,beforeTasks=warpCount,#taskCalls
sit.onSelect({entity=200})
check('Falha de chamada in-place executa original imediatamente',I.IsActive() and #taskCalls==beforeTasks+2 and taskCalls[#taskCalls].teleport and warpCount==beforeWarps+2)
I.Stop(true)
failSmooth=false;delayEntry=false
coords[1]=initial
clock=clock+700
Config.SmoothScenarioEntry=false
beforeWarps,beforeTasks=warpCount,#taskCalls
sit.onSelect({entity=200})
check('Configuração desativada reproduz o original em uma chamada',I.IsActive() and #taskCalls==beforeTasks+1 and taskCalls[#taskCalls].teleport and warpCount==beforeWarps+1)
I.Stop(true)
Config.SmoothScenarioEntry=true
coords[1]=initial
clock=clock+700
beforeTasks=#taskCalls
sit.onSelect({entity=200})
scenarioActiveOverride=false
clock=clock+Config.ScenarioEntryActiveTimeoutMs+1;I.Update()
check('Cenário marcado mas não ativo usa original após tolerância de entrada',#taskCalls==beforeTasks+2 and taskCalls[#taskCalls].teleport)
I.Stop(true)
scenarioActiveOverride=nil
coords[1]=initial
clock=clock+700
beforeTasks=#taskCalls
sit.onSelect({entity=200})
walking=true
clock=clock+250;I.Update()
check('Locomoção inesperada é interrompida rapidamente, sem rota',#taskCalls==beforeTasks+2 and taskCalls[#taskCalls].teleport and not walking)
I.Stop(true)
coords[1]=initial
clock=clock+700
beforeTasks=#taskCalls
sit.onSelect({entity=200})
playingScenario=GetHashKey('PROP_HUMAN_SEAT_CHAIR_GUITAR')
clock=clock+Config.ScenarioEntryStartTimeoutMs+1;I.Update()
check('Cenário incorreto não confirma e chama o cenário autorizado original',#taskCalls==beforeTasks+2 and taskCalls[#taskCalls].hash==GetHashKey('MP_LOBBY_PROP_HUMAN_SEAT_CHAIR'))
I.Stop(true)
-- Um sofá rotacionado e piano devem aproveitar o mesmo cálculo de posição do original.
local function modelOptions(modelName)
    for _,g in ipairs(registrations) do
        for _,m in ipairs(g.models) do if m==modelName then return g.options end end
    end
end
local function startModel(modelName,entity,label)
    for _,o in ipairs(modelOptions(modelName) or {}) do
        if o.label:find(label,1,true)==1 and o.canInteract(entity) then o.onSelect({entity=entity});return true end
    end
    return false
end
entities[210]={pos=vector3(20,20,30),heading=90,bucket=0,model=C.Hash('p_couch01x')}
coords[1]=entities[210].pos
clock=clock+700
beforeTasks=#taskCalls
check('Sofá oferece Sentar',startModel('p_couch01x',210,'Sentar'))
check('Sofá usa entrada alinhada com heading do perfil',I.IsActive() and #taskCalls==beforeTasks+1 and taskCalls[#taskCalls].inPlace and type(lastHeading)=='number')
I.Stop(true)
entities[211]={pos=vector3(25,20,30),heading=45,bucket=0,model=C.Hash('p_piano03x')}
coords[1]=entities[211].pos
clock=clock+700
beforeTasks=#taskCalls
check('Piano permanece disponível',startModel('p_piano03x',211,'Tocar piano'))
local pianoRule=C.models[C.Hash('p_piano03x')].rules[1]
local pianoPos,pianoHeading=C.Transform(pianoRule,entities[211].pos,45)
check('Piano preserva posição e rotação originais antes do cenário',I.IsActive() and #taskCalls==beforeTasks+1 and taskCalls[#taskCalls].inPlace and #(coords[1]-pianoPos)<0.001 and lastHeading==pianoHeading)
I.Stop(true)
check('Nenhuma chamada de cenário no recurso usa navegação (teleport=false)',(function()
    for _,task in ipairs(taskCalls) do if task.hash and not task.inPlace and task.teleport~=true then return false end end
    return true
end)())
-- Enquadramento opcional: limites e isolamento da mecânica.
local seatChoice={action={scenario='MP_LOBBY_PROP_HUMAN_SEAT_CHAIR'}}
local beforeCam=#cameraCalls
Config.SeatCamera.Enabled=false
check('Opção desligada não altera a câmera',not STDEVSeatCamera.Frame(1,seatChoice) and #cameraCalls==beforeCam)
Config.SeatCamera.Enabled=true
firstPerson=true
check('Primeira pessoa respeitada',not STDEVSeatCamera.Frame(1,seatChoice) and #cameraCalls==beforeCam)
firstPerson=false
gameplayCam=false
check('Câmera de outro recurso não é interrompida',not STDEVSeatCamera.Frame(1,seatChoice) and #cameraCalls==beforeCam)
gameplayCam=true
pauseMenu=true
check('Menu de pausa respeitado',not STDEVSeatCamera.Frame(1,seatChoice) and #cameraCalls==beforeCam)
pauseMenu=false
freeAiming=true
check('Mira respeitada',not STDEVSeatCamera.Frame(1,seatChoice) and #cameraCalls==beforeCam)
freeAiming=false
check('Banho/dança/sono não alteram câmera',not STDEVSeatCamera.Frame(1,{action={animation={name='bath'}}})
    and not STDEVSeatCamera.Frame(1,{action={scenario='PROP_HUMAN_SLEEP_BED_PILLOW'}})
    and #cameraCalls==beforeCam)
cameraHeading=-170.0;cameraPitch=-30.0
beforeCam=#cameraCalls
check('Rotação pela direção mais curta cruzando -180/180',STDEVSeatCamera.Frame(1,seatChoice)
    and cameraCalls[beforeCam+1].value<-170.0 and cameraHeading==165.0
    and (function()
        local last=-170.0
        for index=beforeCam+1,#cameraCalls,2 do
            local angle=cameraCalls[index].value
            local delta=(angle-last+180)%360-180
            if delta>0.001 or delta< -2.0 then return false end
            last=angle
        end
        return true
    end)())
cameraHeading=10.0;cameraPitch=-65.0
beforeCam=#cameraCalls
onCameraWait=function() if #cameraCalls>=beforeCam+8 then lookInput=0.1 end end
check('Movimento manual interrompe a transição, sem aplicar o destino',STDEVSeatCamera.Frame(1,seatChoice)
    and #cameraCalls==beforeCam+8 and cameraHeading~=165.0)
lookInput=0;onCameraWait=nil
beforeCam=#cameraCalls
onCameraWait=function() if #cameraCalls>=beforeCam+8 then disabledLookInput=0.1 end end
check('Input desabilitado pelo target também interrompe a transição',STDEVSeatCamera.Frame(1,seatChoice)
    and #cameraCalls==beforeCam+8 and cameraHeading~=165.0)
disabledLookInput=0;onCameraWait=nil
beforeCam=#cameraCalls
onCameraWait=function() if #cameraCalls>=beforeCam+8 then firstPerson=true end end
check('Mudar para primeira pessoa durante a transição cancela o ajuste',STDEVSeatCamera.Frame(1,seatChoice)
    and #cameraCalls==beforeCam+8)
firstPerson=false;onCameraWait=nil
beforeCam=#cameraCalls
local stillSeated=true
onCameraWait=function() if #cameraCalls>=beforeCam+8 then stillSeated=false end end
check('Encerrar ou trocar sessão durante a transição interrompe a câmera',STDEVSeatCamera.Frame(1,seatChoice,function() return stillSeated end)
    and #cameraCalls==beforeCam+8)
onCameraWait=nil
beforeCam=#cameraCalls
cameraReadFailure=true
check('Getter inválido preserva a câmera atual, sem corte',not STDEVSeatCamera.Frame(1,seatChoice)
    and #cameraCalls==beforeCam)
cameraReadFailure=false
Config.SeatCamera.TransitionMs=0
check('Duração zero permite modo instantâneo opcional',STDEVSeatCamera.Frame(1,seatChoice)
    and #cameraCalls==beforeCam+2 and cameraHeading==165.0 and cameraPitch==-4.0)
Config.SeatCamera.TransitionMs=1500
cameraHeading=10.0;cameraPitch=-65.0
Config.SeatCamera.Heading=999
Config.SeatCamera.Pitch=-999
check('Ângulos de configuração limitados',STDEVSeatCamera.Frame(1,seatChoice) and cameraCalls[#cameraCalls-1].value==180.0 and cameraCalls[#cameraCalls].value==-35.0)
Config.SeatCamera.Heading=165.0;Config.SeatCamera.Pitch=-4.0
beforeCam=#cameraCalls
coords[1]=initial;clock=clock+700
failCamera=true
sit.onSelect({entity=200})
I.Update()
check('Falha da câmera não interfere na animação ou reserva',I.IsActive() and not I.IsEntering() and D.Diagnostic().phase=='Animação confirmada' and #cameraCalls==beforeCam)
failCamera=false
I.Update()
check('Falha opcional não causa tentativas repetidas de câmera',#cameraCalls==beforeCam)
I.Stop(true)
clock=clock+700;coords[1]=initial
cameraHeading=10.0;cameraPitch=-65.0
beforeCam=#cameraCalls
onCameraWait=function() if #cameraCalls>=beforeCam+8 then I.Stop(true) end end
sit.onSelect({entity=200})
I.Update()
onCameraWait=nil
check('Levantar no meio da transição encerra sessão e não move mais a câmera',
    not I.IsActive() and #cameraCalls==beforeCam+8 and cameraHeading~=165.0)
-- Erros excepcionais não podem deixar a sessão presa.
clock=clock+700;coords[1]=initial
local realCallback=exports['stdev-core'].AwaitServerCallback
exports['stdev-core'].AwaitServerCallback=function(self,name,timeout,arg)
    local response=realCallback(self,name,timeout,arg)
    if type(response)=='table' and response.ok and response.position then response.position.x=0/0 end
    return response
end
sit.onSelect({entity=200})
check('Posição inválida no retorno da reserva cancela sem prender cliente',not I.IsBusy())
exports['stdev-core'].AwaitServerCallback=realCallback
clock=clock+700;coords[1]=initial
sit.onSelect({entity=200})
check('Reserva de resposta inválida foi liberada; nova interação permitida',I.IsActive())
local realClear=ClearPedTasksImmediately
ClearPedTasksImmediately=function() error('falha simulada ao limpar tarefa') end
I.Stop(true)
ClearPedTasksImmediately=realClear
ClearPedTasks()
check('Erro durante limpeza encerra sessão do cliente',not I.IsBusy())
clock=clock+700;coords[1]=initial
sit.onSelect({entity=200})
check('Erro durante limpeza não mantém a reserva no servidor',I.IsActive())
I.Stop(true)
STDEVTarget.Remove()
check('Remoção de todos os modelos e zonas',removed==#registrations+#zones)
print(('TOTAL FINAL: %d verificações aprovadas; %d grupos de modelos registrados no mock do target.'):format(passed,#registrations))
