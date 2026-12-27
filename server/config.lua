-- Exclusivamente servidor. Nenhuma configuração econômica: ações são cosméticas.
ServerConfig = {
    LeaseMs = 20000,
    ClaimCooldownMs = 650,
    RenewCooldownMs = 2500,
    PositionTolerance = 0.35,
    MaxSeatDistance = 3.5,
    OccupiedRadius = 0.38,
    -- Objetos estáticos de mapa não possuem NetID; posição validada por proximidade.
    -- Desative apenas se quiser limitar o uso a entidades registradas em rede e locais fixos.
    AllowStaticMapObjects = true
}
