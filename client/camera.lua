-- STDEV Development | Enquadramento opcional da câmera de jogo.
-- Não cria câmera de script, não muda zoom/colisão e não bloqueia controles.
STDEVSeatCamera = {}
local Camera=STDEVSeatCamera
local generation=0

local function bounded(value,default,lo,hi)
    value=tonumber(value)
    if not value or value~=value or math.abs(value)==math.huge then value=default end
    return math.max(lo,math.min(hi,value))+0.0
end

local function isSeat(choice)
    local action=choice and choice.action
    if not action or type(action.scenario)~='string' then return false end
    local scenario=action.scenario
    -- Sentar e atividades feitas no assento. Não alterar banho, dança ou sono.
    return scenario:find('SEAT',1,true)~=nil
        or scenario:find('PIANO',1,true)~=nil
        or scenario:find('ORGAN',1,true)~=nil
        or scenario=='WORLD_HUMAN_SIT_FALL_ASLEEP'
end

local function bool(value) return value==true or value==1 end

local function available(ped)
    if ped~=PlayerPedId() or not DoesEntityExist(ped) or IsPedDeadOrDying(ped,true) then return false end
    if type(IsPauseMenuActive)=='function' and IsPauseMenuActive() then return false end
    if type(IsPlayerFreeAiming)=='function' and type(PlayerId)=='function'
        and IsPlayerFreeAiming(PlayerId()) then return false end

    -- RedM: respeitar primeira pessoa e câmeras de outros recursos.
    return bool(Citizen.InvokeNative(0x8660EA714834E412,Citizen.ResultAsInteger()))
        and not bool(Citizen.InvokeNative(0xA24C1D341C6E0D53,1,0,0,Citizen.ResultAsInteger()))
end

local function hasLookInput()
    local function moved(read)
        return type(read)=='function' and
            (math.abs(read(0,0xA987235F))>0.035 or math.abs(read(0,0xD2047988))>0.035)
    end
    return moved(GetControlNormal) or moved(GetDisabledControlNormal)
end

local function wrap(angle) return (angle+180.0)%360.0-180.0 end

local function finite(value)
    return type(value)=='number' and value==value and math.abs(value)<math.huge
end

local function apply(heading,pitch)
    Citizen.InvokeNative(0x5D1EB123EAC5D071,heading,1.0)
    Citizen.InvokeNative(0xFB760AF4F537B8BF,pitch,1.0)
end

local function logFailure(err)
    if Config.DevMode then
        print('[stdev-interactions] Ajuste opcional da câmera indisponível: '..tostring(err))
    end
end

function Camera.Frame(ped,choice,stillSeated)
    local settings=Config.SeatCamera
    if type(settings)~='table' or settings.Enabled~=true or not isSeat(choice) then return false end

    -- Qualquer falha de câmera é local e não pode interromper uma interação.
    local ok,applied=pcall(function()
        if not available(ped) or (stillSeated and not stillSeated()) then return false end
        local heading=bounded(settings.Heading,165.0,-180.0,180.0)
        local pitch=bounded(settings.Pitch,-4.0,-35.0,25.0)
        local duration=bounded(settings.TransitionMs,1500,0,3000)
        generation=generation+1
        local token=generation

        if hasLookInput() then return false end
        if duration==0 then
            apply(heading,pitch)
            return true
        end

        -- Ler os ângulos reais antes de mover; se o artifact não suportar os
        -- getters, preservar a visão atual em vez de provocar um corte brusco.
        local fromHeading=Citizen.InvokeNative(0xC4ABF536048998AA,Citizen.ResultAsFloat())
        local fromPitch=Citizen.InvokeNative(0x99AADEBBA803F827,Citizen.ResultAsFloat())
        if not finite(fromHeading) or not finite(fromPitch) then return false end
        local delta=wrap(heading-fromHeading)
        local start=GetGameTimer()
        CreateThread(function()
            local success,err=pcall(function()
                -- Thread limitada à transição, sem bloquear o mouse ou o controle.
                while generation==token and settings.Enabled==true do
                    if not available(ped) or (stillSeated and not stillSeated())
                        or hasLookInput() then return end
                    local elapsed=GetGameTimer()-start
                    if elapsed<0 then return end
                    if elapsed>=duration then
                        apply(heading,pitch)
                        return
                    end
                    if elapsed>0 then
                        local t=elapsed/duration
                        local ease=t*t*(3.0-2.0*t)
                        apply(wrap(fromHeading+delta*ease),fromPitch+(pitch-fromPitch)*ease)
                    end
                    Wait(0)
                end
            end)
            if not success then logFailure(err) end
        end)
        return true
    end)
    if not ok then logFailure(applied) end
    return ok and applied==true
end
