## ADDED Requirements

### Requirement: Vencimiento posterior a la aprobación del jurado
El modelo SHALL registrar un aviso sin cambiar el estado de la solicitud por el solo
vencimiento de los plazos de los artículos 70 y 71. El aviso es una medida operativa
y no autoriza prórroga, rechazo ni sanción. Continúan vigentes DEC-10 y DEC-11.

#### Scenario: Depósito incompleto
- **GIVEN** una solicitud en APROBADA_POR_JURADO
- **WHEN** vence PLAZO_RPA_ART_70 tras quince días continuos
- **THEN** se notifica al Vicerrectorado Académico y al Consejo Universitario sin cerrar la solicitud
- **AND** ASC-T20 conserva la exigencia de ambos depósitos

#### Scenario: Elevación pendiente
- **GIVEN** una solicitud en DEPOSITADA_PUBLICACIONES
- **WHEN** vence PLAZO_RPA_ART_71 tras treinta días hábiles
- **THEN** se comunica la demora al Vicerrectorado Académico y al Consejo Universitario sin denegar el ascenso
- **AND** ASC-T21 conserva la exigencia de recepción del acta
