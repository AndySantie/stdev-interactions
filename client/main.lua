local D,I,T=STDEVDetection,STDEVInteraction,STDEVTarget
local resource=GetCurrentResourceName()
local promptGroup=GetRandomIntInRange(0,0xffffff)
local stand
local promptGroupText
local initialized=false
local visible=false
local textLabel=Translation[Config.Locale] or Translation['pt-br']

local function show(active)
    if not stand then return end
    if visible~=active then
        visible=active
        UiPromptSetVisible(stand,active)
        UiPromptSetEnabled(stand,active)
    end
    if active then UiPromptSetActiveGroupThisFrame(promptGroup,promptGroupText) end
end
CreateThread(function()
    promptGroupText=CreateVarString(10,'LITERAL_STRING',textLabel.prompt_group)
    stand=PromptRegisterBegin()
    UiPromptSetControlAction(stand,GetHashKey(Config.Keys.standUp))
    UiPromptSetText(stand,CreateVarString(10,'LITERAL_STRING',textLabel.prompt_stand_up))
    UiPromptSetEnabled(stand,false)
    UiPromptSetVisible(stand,false)
    UiPromptSetHoldMode(stand,500)
    UiPromptSetGroup(stand,promptGroup)
    UiPromptRegisterEnd(stand)
    initialized=true
    T.Register()
end)
-- ALT é exclusivamente do ox_target. Só o prompt de levantar usa execução por frame.
CreateThread(function()
    while not initialized do Wait(100) end
    while true do
        if I.IsActive() and D.CanInteract(PlayerPedId()) then
            show(true)
            if UiPromptHasHoldModeCompleted(stand) then I.Stop(true);show(false);Wait(250) else Wait(0) end
        else show(false);Wait(200) end
    end
end)
CreateThread(function()
    while true do
        if I.IsBusy() then I.Update();Wait(I.IsEntering() and 100 or 200) else Wait(500) end
    end
end)

if Config.DevMode then
    RegisterCommand('interacoesdiag',function()
        local d=D.Diagnostic()
        print(('[stdev-interactions] 1.0.0 | %s | %s | ativo=%s | ocupado=%s | ox_target=%s | stdev-core=%s'):format(d.phase,d.detail,tostring(I.IsActive()),tostring(I.IsBusy()),GetResourceState('ox_target'),GetResourceState('stdev-core')))
    end,false)
end

RegisterCommand('levantar',function() if initialized and I.IsBusy() then I.Stop(true) end end,false)
AddEventHandler('onClientResourceStart',function(name)
    if name=='ox_target' and initialized then CreateThread(function() Wait(500);T.Register() end) end
end)
AddEventHandler('onClientResourceStop',function(name)
    if name=='ox_target' then T.Remove();I.Stop(false);return end
    if name=='stdev-core' then I.Stop(false);return end
    if name~=resource then return end
    I.Stop(false)
    T.Remove()
    if stand then UiPromptDelete(stand);stand=nil end
end)
