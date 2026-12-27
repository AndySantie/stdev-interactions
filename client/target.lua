STDEVTarget={}
local T,D,I,C=STDEVTarget,STDEVDetection,STDEVInteraction,STDEVInteractions
local registered,zoneIds,dispatchers={},{},{}
local active=false
local page=nil
local icons={sitting='fa-solid fa-chair',resting='fa-solid fa-bed',drinking_smoking='fa-solid fa-mug-hot',
    instruments='fa-solid fa-music',bathing='fa-solid fa-bath',dancing='fa-solid fa-person',other='fa-solid fa-hand'}
local sitPriority={
    MP_LOBBY_PROP_HUMAN_SEAT_CHAIR=1,PROP_HUMAN_SEAT_CHAIR=2,
    GENERIC_SEAT_BENCH_SCENARIO=3,GENERIC_SEAT_CHAIR_SCENARIO=4
}
local basicRest={PROP_HUMAN_SLEEP_BED_PILLOW=1,PROP_HUMAN_SLEEP_BED_PILLOW_HIGH=2,
    WORLD_PLAYER_SLEEP_BEDROLL=3,WORLD_PLAYER_SLEEP_GROUND=4}
local piano={PROP_HUMAN_PIANO=1,PROP_HUMAN_ABIGAIL_PIANO=1,
    PROP_HUMAN_PIANO_UPPERCLASS=2,PROP_HUMAN_PIANO_RIVERBOAT=3,PROP_HUMAN_PIANO_SKETCHY=4}
local instruments={
    PROP_HUMAN_SEAT_CHAIR_GUITAR=1,PROP_HUMAN_SEAT_CHAIR_BANJO=2,PROP_HUMAN_SEAT_BENCH_HARMONICA=3,
    PROP_HUMAN_SEAT_BENCH_MANDOLIN=4,PROP_HUMAN_SEAT_BENCH_CONCERTINA=5,PROP_HUMAN_SEAT_BENCH_JAW_HARP=6
}
local drinks={
    MP_LOBBY_PROP_HUMAN_SEAT_BENCH_PORCH_DRINKING=1,PROP_HUMAN_SEAT_CHAIR_TABLE_DRINKING=2,
    MP_LOBBY_PROP_HUMAN_SEAT_BENCH_PORCH_SMOKING=3,PROP_HUMAN_SEAT_CHAIR_CIGAR=4,
    PROP_HUMAN_SEAT_CHAIR_SMOKE_ROLL=5,PROP_HUMAN_SEAT_CHAIR_LANGTON=6
}
local extras={
    MP_LOBBY_PROP_HUMAN_SEAT_CHAIR_WHITTLE=true,PROP_HUMAN_SEAT_CHAIR_KNITTING=true,
    PROP_HUMAN_SEAT_CHAIR_READING=true,PROP_HUMAN_SEAT_CHAIR_FAN=true,
    PROP_HUMAN_SEAT_CHAIR_GROOMING_POSH=true,PROP_HUMAN_SEAT_CHAIR_GROOMING_GROSS=true,
    PROP_HUMAN_SEAT_CHAIR_KNIFE_BADASS=true,PROP_HUMAN_SEAT_CHAIR_FISHING_ROD=true
}
local mainLabels={sitting='Sentar',resting='Descansar',piano='Tocar piano',bathing='Tomar banho'}
local pageLabels={instruments='Instrumentos',drinking_smoking='Beber e fumar',resting='Posições de descanso',
    bathing='Cuidados do banho',dancing='Dançar',other='Outras ações',piano='Variações de piano'}
local function normalizedEntity(entity,location)
    if location then return 0 end
    if type(entity)=='table' then entity=entity.entity end
    return type(entity)=='number' and entity or 0
end
local function currentPage(prefix,entity)
    if not page then return nil end
    local t=GetGameTimer()
    if t<page.since or t-page.since>(Config.CategoryTimeoutMs or 20000) then
        page=nil
        return nil
    end
    return page.prefix==prefix and page.entity==entity and page.category or nil
end
local function candidate(entry,entity)
    local ped=PlayerPedId()
    if not active or not D.CanInteract(ped) then return nil end
    local model
    if entry.items[1].rule.objects then
        if entity==0 or not DoesEntityExist(entity) or GetEntityType(entity)~=3 then return nil end
        model=C.Hash(GetEntityModel(entity))
    else entity=nil end
    local best,bestPriority,bestDistance
    local coords=GetEntityCoords(ped)
    for _,item in ipairs(entry.items) do
        local rule=item.rule
        if not model or rule.hashes[model] then
            local choice={rule=rule,action=item.action,actionId=item.id,entity=entity,model=model}
            if I.IsActive() then
                if I.CanChange(choice) and (not bestPriority or item.priority<bestPriority) then
                    best,bestPriority=choice,item.priority
                end
            elseif not I.IsBusy() then
                local data=D.Validate(choice,ped)
                if data then
                    local distance=#(coords-data.target)
                    if not bestPriority or item.priority<bestPriority or (item.priority==bestPriority and distance<bestDistance) then
                        best,bestPriority,bestDistance=choice,item.priority,distance
                    end
                end
            end
        end
    end
    return best
end

local function makeOptions(rules,prefix)
    local primary,secondary={},{}
    local maxRadius=0
    local location=not rules[1].objects
    local function addEntry(collection,key,label,cat,slot,rule,action,id,priority)
        local entry=collection[key]
        if not entry then
            entry={key=key,label=label,cat=cat,slot=slot,items={},rank=priority or 20}
            collection[key]=entry
        end
        entry.items[#entry.items+1]={rule=rule,action=action,id=id,priority=priority or 20}
        entry.rank=math.min(entry.rank,priority or 20)
    end
    local function addPrimary(cat,rule,action,id,priority)
        local slot=rule.label or 'default'
        local label=mainLabels[cat]
        if slot~='default' then label=label..' — '..C.PositionLabel(slot) end
        addEntry(primary,cat..':'..slot,label,cat,slot,rule,action,id,priority)
    end
    local function addSecondary(cat,key,rule,action,id,priority)
        secondary[cat]=secondary[cat] or {}
        -- A mesma ação não é repetida para esquerda/direita. Fora de sessão, escolhe o lugar válido mais próximo.
        addEntry(secondary[cat],key,action.label,cat,nil,rule,action,id,priority)
    end
    for _,rule in ipairs(rules) do
        maxRadius=math.max(maxRadius,rule.radius)
        for id,action in ipairs(rule.actions) do
            local key=action.scenario or action.animation.name
            if sitPriority[key] then
                addPrimary('sitting',rule,action,id,sitPriority[key])
            elseif action.category=='resting' then
                if basicRest[key] then addPrimary('resting',rule,action,id,basicRest[key]) end
                if key~='PROP_HUMAN_SLEEP_BED_PILLOW' then addSecondary('resting',key,rule,action,id,20) end
            elseif piano[key] then
                addPrimary('piano',rule,action,id,piano[key])
                if Config.ShowExtraActions and piano[key]>1 then addSecondary('piano',key,rule,action,id,piano[key]) end
            elseif action.category=='bathing' then
                if key=='bathing_idle_02' then addPrimary('bathing',rule,action,id,1)
                else addSecondary('bathing',key,rule,action,id,20) end
            elseif action.category=='dancing' then
                addSecondary('dancing',key,rule,action,id,20)
            elseif instruments[key] then
                addSecondary('instruments',key,rule,action,id,instruments[key])
            elseif drinks[key] then
                -- Variantes de cigarro não ocupam a lista ao lado de Fumar cigarro.
                if key~='PROP_HUMAN_SEAT_CHAIR_LANGTON' or Config.ShowExtraActions then
                    addSecondary('drinking_smoking',key,rule,action,id,drinks[key])
                end
            elseif Config.ShowExtraActions and extras[key] then
                addSecondary('other',key,rule,action,id,20)
            end
        end
    end

    local options,names={},{}
    local function add(name,label,cat,visible,handler)
        local function select(payload)
            local entity=normalizedEntity(payload,location)
            if not active or not visible(entity) then return end
            D.Trace('Seleção ALT',label)
            handler(entity)
        end
        dispatchers[name]=select
        options[#options+1]={name=name,label=label,icon=icons[cat] or icons.other,distance=maxRadius,
            canInteract=function(entity) return visible(normalizedEntity(entity,location))==true end,
            onSelect=select,action=select,event='stdev-interactions:targetSelect',type='client'}
        names[#names+1]=name
    end
    local function sorted(entries)
        local list={}
        for _,entry in pairs(entries) do list[#list+1]=entry end
        table.sort(list,function(a,b) if a.rank~=b.rank then return a.rank<b.rank end return a.key<b.key end)
        return list
    end
    local function root(entity) return currentPage(prefix,entity)==nil end
    local function execute(entry,entity)
        local choice=candidate(entry,entity)
        if not choice then D.Notify('Objeto não disponível ou fora do alcance.');return end
        page=nil
        if I.IsActive() then I.Change(choice) else I.Start(choice) end
    end
    for id,entry in ipairs(sorted(primary)) do
        local item=entry
        add(prefix..'_main_'..id,item.label,item.cat,function(entity)
            return root(entity) and not I.IsActive() and candidate(item,entity)~=nil
        end,function(entity)execute(item,entity)end)
    end
    local primaryList=sorted(primary)
    -- Levantar aparece apenas no mesmo objeto/local ocupado; Backspace continua disponível.
    if #primaryList>0 then
        add(prefix..'_leave','Levantar','other',function(entity)
            if not root(entity) or not I.IsActive() then return false end
            for _,item in ipairs(primaryList) do if candidate(item,entity) then return true end end
            return false
        end,function() page=nil;I.Stop(true)end)
    end
    local pageOrder={'instruments','drinking_smoking','resting','bathing','dancing','piano','other'}
    for _,cat in ipairs(pageOrder) do
        if secondary[cat] then
            local category=cat
            local list=sorted(secondary[cat])
            local function any(entity)
                for _,item in ipairs(list) do if candidate(item,entity) then return true end end
                return false
            end
            add(prefix..'_category_'..category,pageLabels[category],category,function(entity)
                return root(entity) and any(entity)
            end,function(entity)
                page={prefix=prefix,entity=entity,category=category,since=GetGameTimer()}
                -- Alguns forks encerram o target após selecionar; o próximo ALT utiliza esta categoria local.
                D.Notify('Abra o ALT novamente para escolher a ação.','info')
            end)
            for id,entry in ipairs(list) do
                local item=entry
                add(prefix..'_'..category..'_'..id,item.label,category,function(entity)
                    return currentPage(prefix,entity)==category and candidate(item,entity)~=nil
                end,function(entity)execute(item,entity)end)
            end
        end
    end
    if next(secondary) then
        add(prefix..'_back','Voltar','other',function(entity)
            return currentPage(prefix,entity)~=nil
        end,function()page=nil end)
    end
    return options,names
end

-- Exclusivamente local; a ação selecionada continua sujeita à validação do servidor.
AddEventHandler('stdev-interactions:targetSelect',function(data)
    if type(data)~='table' or type(data.name)~='string' then return end
    local select=dispatchers[data.name]
    if select then select(data) end
end)

function T.Remove()
    active=false
    page=nil
    if GetResourceState('ox_target')=='started' then
        for _,group in ipairs(registered) do
            pcall(function() exports.ox_target:removeModel(group.models,group.names) end)
        end
        for _,id in ipairs(zoneIds) do pcall(function() exports.ox_target:removeZone(id) end) end
    end
    registered,zoneIds,dispatchers={},{},{}
end
function T.Register()
    T.Remove()
    if GetResourceState('ox_target')~='started' then return end
    local ok,err=pcall(function()
        local groups,keys={},{}
        for _,modelName in ipairs(C.modelList) do
            local model=C.models[C.Hash(modelName)]
            local ids={}
            for _,rule in ipairs(model.rules) do ids[#ids+1]=rule.id end
            local key=table.concat(ids,',')
            if not groups[key] then groups[key]={models={},rules=model.rules};keys[#keys+1]=key end
            table.insert(groups[key].models,modelName)
        end
        for index,key in ipairs(keys) do
            local group=groups[key]
            local options,names=makeOptions(group.rules,'stdev_interactions_m'..index)
            registered[#registered+1]={models=group.models,names=names}
            exports.ox_target:addModel(group.models,options)
        end
        for _,rule in ipairs(C.locations) do
            local options=makeOptions({rule},'stdev_interactions_l'..rule.id)
            local id=exports.ox_target:addSphereZone({
                name='stdev_interactions_zone_'..rule.id,coords=vector3(rule.x,rule.y,rule.z),
                radius=0.75,debug=false,drawSprite=false,options=options
            })
            if not id then error('Zona não registrada: '..rule.id) end
            zoneIds[#zoneIds+1]=id
        end
    end)
    if ok then active=true;D.Trace('Target pronto',#registered..' grupos / '..#zoneIds..' zonas')
    else
        T.Remove()
        print('[stdev-interactions] Não foi possível registrar as opções no ox_target. Verifique a versão compatível com RedM.')
        if Config.DevMode then print(tostring(err)) end
    end
end
