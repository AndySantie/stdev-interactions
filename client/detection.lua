STDEVDetection = {}
local D, C = STDEVDetection, STDEVInteractions

local diagnostic={phase='Inicializando',detail='',time=0}
function D.Trace(phase,detail)
    diagnostic={phase=tostring(phase),detail=tostring(detail or ''),time=GetGameTimer()}
    if Config.DevMode then print(('[stdev-interactions] %s | %s'):format(diagnostic.phase,diagnostic.detail)) end
end
function D.Diagnostic() return diagnostic end

function D.Notify(message, kind)
    D.Trace('Aviso',message)
    local ok = pcall(function() exports['stdev-core']:Notify(message, kind or 'error', 3500) end)
    if not ok then print('[stdev-interactions] '..message) end
end

local function activeCheck(fn, ...)
    return type(fn) == 'function' and fn(...)
end

function D.CanInteract(ped)
    return ped ~= 0 and DoesEntityExist(ped) and IsPedHuman(ped)
        and not IsPedDeadOrDying(ped, true) and not IsPedInCombat(ped, 0)
        and not activeCheck(IsPedOnMount,ped) and not activeCheck(IsPedInAnyVehicle,ped,false)
        and not activeCheck(IsPedRagdoll,ped) and not activeCheck(IsPedFalling,ped)
        and not activeCheck(IsPedSwimming,ped) and not activeCheck(IsPedCuffed,ped)
        and not C.IsBanned(GetEntityCoords(ped))
end

-- Recalcular na seleção e depois de qualquer callback assíncrono.
function D.Validate(choice, ped)
    if not D.CanInteract(ped) or not choice then return nil end
    local rule, action=choice.rule,choice.action
    if not C.Compatible(rule,ped) or not C.Compatible(action,ped) then return nil end
    local origin, heading, netId
    if rule.objects then
        local entity=choice.entity
        if not entity or entity==0 or not DoesEntityExist(entity) or GetEntityType(entity)~=3
            or C.Hash(GetEntityModel(entity))~=choice.model or not rule.hashes[choice.model] then return nil end
        origin,heading=GetEntityCoords(entity),GetEntityHeading(entity)
        local networked=NetworkGetEntityIsNetworked(entity)
        netId=networked and NetworkGetNetworkIdFromEntity(entity) or 0
        if networked and netId==0 then return nil end
    else
        origin,heading,netId=vector3(rule.x,rule.y,rule.z),rule.heading,0
    end
    local coords=GetEntityCoords(ped)
    if #(coords-origin)>rule.radius+0.1 or C.IsBanned(origin) then return nil end
    local target,orientation=C.Transform(rule,origin,heading)
    if #(coords-target)>3.4 or C.IsBanned(target) then return nil end
    return {origin=origin,heading=heading,target=target,orientation=orientation,netId=netId}
end
