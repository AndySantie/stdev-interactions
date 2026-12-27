local C = STDEVInteractions
local core = exports['stdev-core']
local leases, attempts = {}, {}
local sequence = 0
local registered = false

local function finite(n)
    return type(n) == 'number' and n == n and math.abs(n) < 100000
end
local function integer(n, min, max)
    return type(n) == 'number' and n == n and n % 1 == 0 and n >= min and n <= max
end
local function now() return GetGameTimer() end
local function expired(t, start, window) return t < start or t - start >= window end

local function validCoords(coords)
    return coords ~= nil and finite(coords.x) and finite(coords.y) and finite(coords.z)
end

-- Resolver posição e orientação em rede sem confiar na geometria enviada pelo cliente.
-- Uma entidade pode desaparecer ou ficar indisponível entre as chamadas do servidor.
local function networkPose(netId,model,bucket)
    local ok,origin,heading = pcall(function()
        local entity = NetworkGetEntityFromNetworkId(netId)
        if entity == 0 or not DoesEntityExist(entity) or GetEntityType(entity) ~= 3
            or C.Hash(GetEntityModel(entity)) ~= model or GetEntityRoutingBucket(entity) ~= bucket then
            return nil
        end
        local coords,rotation = GetEntityCoords(entity),GetEntityHeading(entity)
        if not validCoords(coords) or not finite(rotation) then return nil end
        return coords,rotation
    end)
    if ok then return origin,heading end
end

local function character(src)
    local ok, id = pcall(function() return core:GetCharacterId(src) end)
    if ok and id ~= nil and id ~= 'nil' and id ~= '' then return tostring(id) end
end

-- Mesmo padrão de posição do STDEV Farming homologado: ped do servidor + coordenadas.
-- GetEntityHealth e DoesEntityExist podem reportar estado incompleto em artifacts RedM.
-- Não usar saúde do ped no servidor como requisito de uma ação exclusivamente cosmética.
local function playerContext(src)
    if not GetPlayerName(src) then return nil, 'Jogador não está conectado.' end
    local ped = tonumber(GetPlayerPed(src))
    if not ped or ped == 0 then return nil, 'Posição do personagem ainda não sincronizada.' end
    local ok, coords = pcall(GetEntityCoords,ped)
    if not ok or not validCoords(coords)
        or (coords.x==0 and coords.y==0 and coords.z==0) then
        return nil, 'Posição do personagem ainda não sincronizada.'
    end
    if C.IsBanned(coords) then return nil, 'Interações bloqueadas neste local.' end
    return {ped=ped,coords=coords,character=character(src),bucket=GetPlayerRoutingBucket(src)}
end

local function validLease(src, lease, t)
    if expired(t, lease.last, ServerConfig.LeaseMs) then return false end
    local context = playerContext(src)
    if not context or context.ped~=lease.ped or context.bucket~=lease.bucket then return false end
    -- O ID do personagem enriquece a reserva, mas não bloqueia ações sem economia/inventário.
    if lease.character and context.character and context.character~=lease.character then return false end
    if #(context.coords - lease.position) > ServerConfig.MaxSeatDistance then return false end
    if not lease.character and context.character then lease.character=context.character end
    if lease.netId ~= 0 then
        local origin,heading = networkPose(lease.netId,lease.model,lease.bucket)
        if not origin or #(origin - lease.origin) > ServerConfig.PositionTolerance
            or math.abs((heading-lease.heading+180)%360-180)>20
            or C.IsBanned(origin) then return false end
    end
    return true
end

local function deny(message) return {ok=false, message=message} end
local function claim(src, reply, request)
    local t = now()
    if attempts[src] and not expired(t, attempts[src], ServerConfig.ClaimCooldownMs) then
        return reply(deny('Aguarde um instante antes de tentar novamente.'))
    end
    attempts[src] = t
    if not registered or type(request) ~= 'table' then return reply(deny('Interação indisponível.')) end
    if not integer(request.rule,1,#C.rules) or not integer(request.action,1,1000)
        or not integer(request.netId,0,2147483647) then return reply(deny('Interação inválida.')) end
    local rule = C.rules[request.rule]
    if not rule.actions[request.action] then return reply(deny('Ação inválida.')) end
    local context,reason=playerContext(src)
    if not context then return reply(deny(reason)) end
    local coords,bucket=context.coords,context.bucket
    local origin, heading, model
    if rule.objects then
        if not integer(request.model,0,0xffffffff) or not rule.hashes[request.model] then
            return reply(deny('Objeto não permitido.'))
        end
        model = request.model
        if request.netId ~= 0 then
            origin, heading = networkPose(request.netId,model,bucket)
            if not origin then return reply(deny('Objeto indisponível.')) end
        elseif ServerConfig.AllowStaticMapObjects then
            -- O servidor não enxerga a maior parte dos props estáticos do mapa.
            -- Aceita somente um perfil conhecido e posição próxima do ped OneSync.
            if not finite(request.x) or not finite(request.y) or not finite(request.z)
                or not finite(request.heading) or request.heading < -360 or request.heading > 360 then
                return reply(deny('Posição inválida.'))
            end
            origin, heading = vector3(request.x,request.y,request.z), request.heading
        else
            return reply(deny('Objeto do mapa não autorizado.'))
        end
    else
        if request.netId ~= 0 then return reply(deny('Local inválido.')) end
        origin, heading = vector3(rule.x,rule.y,rule.z), rule.heading
    end
    local position = C.Transform(rule, origin, heading)
    if not validCoords(position) or C.IsBanned(origin) or C.IsBanned(position)
        or #(coords - origin) > rule.radius + ServerConfig.PositionTolerance
        or #(coords - position) > ServerConfig.MaxSeatDistance then
        return reply(deny('Aproxime-se do local para interagir.'))
    end
    -- Não existe Wait entre a conferência e a reserva; cada jogador ocupa apenas um local.
    local previous = leases[src]
    if previous then
        if validLease(src,previous,t) then return reply(deny('Você já está usando uma interação.')) end
        leases[src] = nil
    end
    for owner, lease in pairs(leases) do
        if expired(t,lease.last,ServerConfig.LeaseMs) then
            leases[owner] = nil
        elseif lease.bucket == bucket and #(position - lease.position) < ServerConfig.OccupiedRadius then
            if validLease(owner,lease,t) then return reply(deny('Este lugar já está ocupado.')) end
            leases[owner] = nil
        end
    end
    sequence = sequence + 1
    local token = ('%d:%d:%d'):format(src,t,sequence)
    leases[src] = {token=token, position=position, origin=origin, heading=heading, model=model, netId=request.netId,
        character=context.character,ped=context.ped,bucket=bucket,last=t,renew=t}
    reply({ok=true,token=token,position={x=position.x,y=position.y,z=position.z}})
end

local function renew(src, reply, token)
    local lease = leases[src]
    if type(token) ~= 'string' or #token > 80 or not lease or lease.token ~= token then return reply(false) end
    local t = now()
    if not validLease(src,lease,t) then leases[src] = nil; return reply(false) end
    if not expired(t,lease.renew,ServerConfig.RenewCooldownMs) then return reply(true) end
    lease.renew, lease.last = t, t
    reply(true)
end

RegisterNetEvent('stdev-interactions:release', function(token)
    local src = source
    local lease = leases[src]
    if type(token) == 'string' and #token <= 80 and lease and token == lease.token then leases[src] = nil end
end)
AddEventHandler('playerDropped', function() leases[source]=nil; attempts[source]=nil end)
AddEventHandler('stdev-core:characterUnloaded', function(src)
    if tonumber(src) then leases[tonumber(src)] = nil; attempts[tonumber(src)] = nil end
end)

local function register()
    registered = false
    local ok, result = pcall(function()
        if not core:RegisterResource('1.1.0-beta.13') then return false end
        return core:RegisterServerCallback('stdev-interactions:claim',claim)
            and core:RegisterServerCallback('stdev-interactions:renew',renew)
    end)
    registered = ok and result == true
    if not registered then print('[stdev-interactions] STDEV Core 1.1.0-beta.13 ou API compatível é necessário.') end
end
CreateThread(function() register() end)
AddEventHandler('onResourceStop', function(resource)
    if resource == 'stdev-core' then registered=false; leases={}; attempts={} end
end)
AddEventHandler('onResourceStart', function(resource)
    if resource == 'stdev-core' then CreateThread(function() Wait(1000); register() end) end
end)

CreateThread(function()
    while true do
        Wait(5000)
        local t=now()
        for src, lease in pairs(leases) do
            if not validLease(src,lease,t) then leases[src]=nil end
        end
        for src, timestamp in pairs(attempts) do
            if expired(t,timestamp,30000) then attempts[src]=nil end
        end
    end
end)
