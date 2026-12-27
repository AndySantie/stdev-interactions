-- Novos modelos conferidos no catálogo femga/rdr3_discoveries e RedM Natives.
-- Os nomes são confirmados; os offsets são pontos de partida e exigem validação em jogo.
-- Alterações de mapas podem exigir um perfil próprio em shared/interactions.lua.
local function add(objects, actions, radius, x, y, z, heading, label, compat, effect)
    Config.Interactions[#Config.Interactions + 1] = {
        objects = objects, radius = radius, x = x, y = y, z = z, heading = heading,
        label = label, isCompatible = compat, effect = effect,
        scenarios = effect and nil or actions, animations = effect and actions or nil,
        experimental = true
    }
    if effect then Config.Interactions[#Config.Interactions].scenarios = nil end
end

-- Preservar o nível inferior da beliche e distingui-lo do superior.
add({'p_bedbunk03x'}, BedScenarios, 2.0, 0, 0, 0.5, 180, 'lower', IsPedHuman)
Config.Interactions[#Config.Interactions].experimental = false

if not Config.ExperimentalProps then return end

local chairs = {
    'p_chair05x_sea', 'p_chair34x', 'p_chaircomfy16x',
    'p_chairdeck01x', 'p_chairdoctor02x', 'p_chairironnbx01x',
    'p_chairnbx02x', 'p_chairwicker03x', 'p_chestchair01x',
    'p_gen_chair06x', 'p_gen_chair08x', 'p_gen_chairpokerfancy01x',
    'p_pianochair01x', 'p_benchpiano02x', 'p_gen_benchpiano01x_tc01',
    'p_theaterchair02a01x', 'p_theaterchair02b01x', 'p_theaterchair02c01x',
    'mp007_p_mp_chairdesk01x', 'mp007_p_nat_chairfolding02x',
    'p_sit_chairwicker01c', 'p_sit_chairwicker01d', 'p_sit_chairwicker01e',
    's_bfchair04x', 's_chair04x'
}
add(chairs, GenericChairAndBenchScenarios, 1.65, 0, 0, 0.5, 180, nil, IsPedAdult)
add(chairs, GenericChairAndBenchScenarios, 1.65, 0, 0, 0.4, 180, nil, IsPedChild)

local stools = {
    'p_stool11x', 'p_stool013x', 'p_stool15x', 'p_stool16x',
    'p_gen_stool01x', 'p_gen_stool03x', 'p_boxlrgstool01x',
    'p_dressinglbstool01x', 'mp009_p_mp_stool01x', 's_stoolfoldingstatic01x'
}
add(stools, GenericChairAndBenchScenarios, 1.65, 0, 0, 0.5, 180, nil, IsPedHuman)

local wide = {
    'p_benchnbx01x', 'p_benchannsaloon01x', 'p_couch03x', 'p_loveseat02x',
    'p_new_rich_bench2x', 'p_new_stonebench02x', 'p_religious_bench',
    'p_victoriansofa01x', 'p_chaircomfycombo01x'
}
add(wide, GenericChairAndBenchScenarios, 2.0, 0.48, 0, 0.5, 180, 'left', IsPedHuman)
add(wide, GenericChairAndBenchScenarios, 2.0, -0.48, 0, 0.5, 180, 'right', IsPedHuman)
add({'p_barberchair01x','p_barberchair02x','p_barberchair03x','p_medwheelchair01x'},
    GenericChairAndBenchScenarios, 1.75, 0, 0, 0.65, 180, nil, IsPedAdult)

local beds = {
    'p_bed01x','p_bed02bx','p_bed02x','p_bed04x','p_bed08x','p_bed15brassx',
    'p_bed18x','p_bed_abigail3x','p_bedindian04x','p_bedlog01x',
    'p_bedsleptin01x','p_bedsleptinold04x','p_bedundone_trelawny01x',
    'p_gen_bedsleptin01x_tc01','p_gen_bedsleptin02x','p_opensleeper_bed01x',
    'p_opensleeper_tre2_bed01','mp007_p_bed_nat01x','s_bed17x','s_bedarthur01x'
}
add(beds, BedScenarios, 2.0, 0, 0, 0.55, 180, nil, IsPedHuman)
add({'p_bedking01x'}, BedScenarios, 2.0, -0.5, 0.5, 0.65, 180, 'left', IsPedHuman)
add({'p_bedking01x'}, BedScenarios, 2.0, 0.5, 0.5, 0.65, 180, 'right', IsPedHuman)
add({'p_bedmosquitonet01x'}, BedScenarios, 2.0, 0, 0, 0.5, 180, nil, IsPedHuman)

add({
    'p_ambfloorroll01x','p_mattress03x','p_mattress08x','p_oldmattress01x',
    'mp007_p_mp_oldmattress01x','p_cs_mattress01x','p_gen_bedrollopen01x',
    'p_gen_bedrollopen02x','proc_bedrollopen01x'
}, BedScenarios, 1.65, 0, 0, 0, 180, nil, IsPedHuman)

add({'p_bath02bx','p_tub01bx','p_tub02x','p_val_hotel_int_tub_01x'},
    BathingAnimations, 2.0, 0, 0.5, 0.75, 180, nil, IsPedHuman, 'clean')
add({'p_gen_piano01x_tc01','sha_man_piano02'}, PianoScenarios, 2.0,
    0, -0.75, 0.5, 0, nil, IsPedHuman)
