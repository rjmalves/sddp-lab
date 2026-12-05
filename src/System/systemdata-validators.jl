# CONSISTENCY ------------------------------------------------------------------------------

function check_consistency(s::SystemData)
    check_consistency(s.buses)
    check_consistency(s.lines)
    check_consistency(s.hydros)
    check_consistency(s.thermals)
    bus_ids = get_ids(s.buses)
    for l in s.lines.entities, bus_id in (l.source_bus_id, l.target_bus_id)
        bus_id in bus_ids || error("Line $(l.id) - bus_id ($bus_id) not found in buses")
    end
    for h in s.hydros.entities
        h.bus_id in bus_ids ||
            error("Hydro $(h.id) - bus_id ($(h.bus_id)) not found in buses")
    end
    for t in s.thermals.entities
        t.bus_id in bus_ids ||
            error("Thermal $(t.id) - bus_id ($(t.bus_id)) not found in buses")
    end
    return nothing
end
