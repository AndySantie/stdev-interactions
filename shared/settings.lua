-- STDEV Interactions | Configuração compartilhada.
Config = {
    Locale = 'pt-br',
    DevMode = false,                 -- Diagnóstico opcional, desligado na distribuição.
    ShowExtraActions = false,        -- Ative apenas se quiser ações secundárias de ambientação.
    CategoryTimeoutMs = 20000,       -- Categorias locais do ALT, sem depender de openMenu/menuName.
    SmoothScenarioEntry = true,      -- Posicionamento original + animação de entrada no próprio lugar.
    ScenarioEntryStartTimeoutMs = 800, -- Se o cenário nem começar, usa rapidamente o método original.
    ScenarioEntryActiveTimeoutMs = 2400, -- Tolerância para conclusão de uma entrada já iniciada.
    SeatCamera = {
        Enabled = true,             -- Suaviza o enquadramento da câmera nativa após sentar.
        Heading = 165.0,            -- Aproximadamente de frente, em leve ângulo lateral.
        Pitch = -4.0,               -- Próximo ao nível dos olhos, sem vista de cima.
        TransitionMs = 1500,        -- Duração da transição suave; 0 = instantânea.
    },
    TeleportBackOnStop = true,       -- Retorna apenas ao levantar voluntariamente.
    ExperimentalProps = true,        -- Modelos adicionais; ajuste offsets após teste no RedM.
    Keys = { standUp = 'INPUT_QUIT' },
}

-- Areas where prompts/menus are disabled
Config.BannedAreas = {
    {
        coords = vector3(-306.482, 809.1139, 118.98),
        radius = 5,
    },
}

-- Interaction categories for menu organization
Config.Categories = {
    sitting = {
        label = 'Sentar',
        scenarios = {
            'GENERIC_SEAT_BENCH_SCENARIO',
            'GENERIC_SEAT_CHAIR_SCENARIO',
            'MP_LOBBY_PROP_HUMAN_SEAT_CHAIR',
            'MP_LOBBY_PROP_HUMAN_SEAT_CHAIR_WHITTLE',
            'PROP_HUMAN_SEAT_CHAIR',
            'PROP_HUMAN_SEAT_CHAIR_PORCH',
            'PROP_HUMAN_SEAT_CHAIR_READING',
            'PROP_CAMP_FIRE_SEAT_CHAIR',
        }
    },
    drinking_smoking = {
        label = 'Beber e fumar',
        scenarios = {
            'MP_LOBBY_PROP_HUMAN_SEAT_BENCH_PORCH_DRINKING',
            'PROP_HUMAN_SEAT_CHAIR_TABLE_DRINKING',
            'MP_LOBBY_PROP_HUMAN_SEAT_BENCH_PORCH_SMOKING',
            'PROP_HUMAN_SEAT_CHAIR_LANGTON', -- cigar pose
            'PROP_HUMAN_SEAT_CHAIR_SMOKE_ROLL',
            'PROP_HUMAN_SEAT_CHAIR_CIGAR',
        }
    },
    instruments = {
        label = 'Instrumentos',
        scenarios = {
            'PROP_HUMAN_SEAT_CHAIR_BANJO',
            'PROP_HUMAN_SEAT_BENCH_CONCERTINA',
            'PROP_HUMAN_SEAT_CHAIR_GUITAR',
            'PROP_HUMAN_SEAT_BENCH_HARMONICA',
            'PROP_HUMAN_SEAT_BENCH_JAW_HARP',
            'PROP_HUMAN_SEAT_BENCH_MANDOLIN',
            'PROP_HUMAN_PIANO',
            'PROP_HUMAN_PIANO_UPPERCLASS',
            'PROP_HUMAN_PIANO_RIVERBOAT',
            'PROP_HUMAN_PIANO_SKETCHY',
            'PROP_HUMAN_ABIGAIL_PIANO',
        }
    },
    other = {
        label = 'Outras ações',
        scenarios = {}
    }
}

