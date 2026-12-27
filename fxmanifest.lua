fx_version 'cerulean'
game 'rdr3'
rdr3_warning 'I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships.'
lua54 'yes'

name 'stdev-interactions'
author 'STDEV Development (adaptação; original Spooni Development)'
description 'Interações imersivas com objetos e locais em RedM, RSG/VORP via STDEV Core'
version '1.0.0'

shared_scripts {
    'shared/settings.lua',
    'shared/translation.lua',
    'shared/common.lua',
    'shared/interactions.lua',
    'shared/extra_props.lua',
    'shared/catalog.lua'
}
client_scripts {
    'client/detection.lua',
    'client/camera.lua',
    'client/interaction.lua',
    'client/target.lua',
    'client/main.lua'
}
server_scripts {'server/config.lua','server/main.lua'}

dependencies {'/onesync','stdev-core','ox_target'}
