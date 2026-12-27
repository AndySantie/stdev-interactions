-- Índices compartilhados entre cliente e servidor; nenhum evento ou efeito econômico.
STDEVInteractions = { models = {}, modelList = {}, locations = {}, rules = {}, maxRadius = 0 }
local C = STDEVInteractions
local positions = {left='Esquerda',right='Direita',middle='Centro',up='Parte superior',lower='Parte inferior',default='Única'}
local categories = {
    resting='Descansar', bathing='Banho', dancing='Dança',
    sitting='Sentar', drinking_smoking='Beber e fumar', instruments='Instrumentos', other='Outras ações'
}
function C.Hash(value)
    return (type(value) == 'number' and value or GetHashKey(value)) & 0xffffffff
end
function C.IsBanned(coords)
    for _, area in ipairs(Config.BannedAreas or {}) do
        if #(coords - area.coords) < area.radius then return true end
    end
    return false
end
function C.Compatible(record, ped)
    return not record.isCompatible or record.isCompatible(ped)
end
function C.Transform(rule, origin, heading)
    if not rule.objects then return vector3(rule.x,rule.y,rule.z), rule.heading % 360 end
    local r = math.rad(heading)
    return vector3(
        origin.x + rule.x * math.cos(r) - rule.y * math.sin(r),
        origin.y + rule.x * math.sin(r) + rule.y * math.cos(r),
        origin.z + rule.z
    ), (heading + rule.heading) % 360
end
function C.Category(rule, scenario)
    if rule.scenarios == BedScenarios then return 'resting' end
    if rule.scenarios == PianoScenarios then return 'instruments' end
    if rule.animations == BathingAnimations then return 'bathing' end
    if rule.animations == DancingAnimations then return 'dancing' end
    for key, data in pairs(Config.Categories) do
        for _, name in ipairs(data.scenarios or {}) do
            if name == scenario then return key end
        end
    end
    return 'other'
end
function C.Kind(rule)
    if rule.scenarios == BedScenarios then return 'Cama / descanso' end
    if rule.scenarios == PianoScenarios then return 'Piano / órgão' end
    if rule.animations == BathingAnimations then return 'Banheira' end
    if rule.animations == DancingAnimations then return 'Palco / dança' end
    return 'Assento'
end
function C.PositionLabel(label) return positions[label or 'default'] or label end
function C.CategoryLabel(key) return categories[key] or categories.other end

for id, rule in ipairs(Config.Interactions) do
    rule.id = id
    rule.actions = {}
    for _, scenario in ipairs(rule.scenarios or {}) do
        rule.actions[#rule.actions+1] = {
            label = scenario.label or scenario.name, scenario = scenario.name,
            isCompatible = scenario.isCompatible, category = C.Category(rule, scenario.name)
        }
    end
    for _, anim in ipairs(rule.animations or {}) do
        rule.actions[#rule.actions+1] = {
            label = anim.label or anim.name, animation = anim,
            isCompatible = anim.isCompatible, category = C.Category(rule)
        }
    end
    rule.hashes = {}
    C.rules[id] = rule
    C.maxRadius = math.max(C.maxRadius,rule.radius)
    if rule.objects then
        for _, model in ipairs(rule.objects) do
            local hash = C.Hash(model)
            if not rule.hashes[hash] then
                rule.hashes[hash] = true
                if not C.models[hash] then
                    C.models[hash] = { name=model, rules={} }
                    C.modelList[#C.modelList+1] = model
                end
                table.insert(C.models[hash].rules,rule)
            end
        end
    else
        C.locations[#C.locations+1] = rule
    end
end
