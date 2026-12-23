# Physical invariants of a simulated operation, checked on the in-memory simulation
# artifact. The parameters (loads, limits, costs, block durations) are read from the
# study itself, so the same checks apply to the 1dtoy and to all its variants.
#
# The expected values are computed independently of the model builder:
#   - load of a block = load row of that node with the block name of the node's stage,
#     or the node's row without block;
#   - water balance: STORAGE_OUT = STORAGE_IN + 0.0036 * (sum(tau_k) * INFLOW
#     - sum(tau_k * OUTFLOW_k) + upstream outflows), whatever the block mode;
#   - stage cost = sum_k tau_k * (thermal cost + deficit cost + exchange penalty
#     + spillage penalty).

import SDDPlab: Engines, Inputs, System, Scenarios

const HM3_PER_M3S_HOUR = 0.0036

function __node_hours(node)
    return Float64(Engines.Dates.value(node.end_datetime - node.start_datetime)) /
           3_600_000.0
end

function __expected_load(load, bus_id, node_id, block_name)
    for v in load.values
        v.bus_id == bus_id &&
            v.node_id == node_id &&
            v.block_name == block_name &&
            return v.value
    end
    for v in load.values
        v.bus_id == bus_id && v.node_id == node_id && v.block_name == "" && return v.value
    end
    return error("No load for bus $bus_id, node $node_id, block '$block_name'")
end

# Violations of each invariant, as messages (at most `max_msgs` kept per invariant)
function __physics_violations(study, artifact; atol = 1e-4, rtol = 1e-6, max_msgs = 5)
    files = Inputs.get_files(study.inputs)
    system = System.get_system(files)
    scenarios = Scenarios.get_scenarios(files)
    nodes = Dict(Int(n.id) => n for n in Scenarios.get_graph(scenarios).nodes)
    buses = System.get_buses_entities(system)
    hydros = System.get_hydros_entities(system)
    thermals = System.get_thermals_entities(system)
    lines = System.get_lines_entities(system)

    # Back to physical units (stage_objective, bellman_term and TOTAL_COST included)
    sims = Engines._unscale_simulations(artifact.simulations, artifact.scaling)

    violations = Dict(
        k => String[] for k in (
            "load-balance",
            "water-balance",
            "bounds",
            "state-chaining",
            "stage-cost",
            "total-cost",
            "final-future-cost",
        )
    )
    function check!(name, ok, msg)
        ok || length(violations[name]) >= max_msgs || push!(violations[name], msg())
        return nothing
    end
    close(a, b) = isapprox(a, b; atol = atol, rtol = rtol)

    for (s, sim) in enumerate(sims), (t, d) in enumerate(sim)
        node = Int(d[:node_index])
        bc = Scenarios.get_block_config(scenarios, Int(nodes[node].stage))
        tau_k = Scenarios.get_block_durations(bc, __node_hours(nodes[node]))
        names = Scenarios.has_blocks(bc) ? [b.name for b in bc.blocks] : [""]
        where = "series $s, step $t (node $node)"

        tg, hg, def = d[:THERMAL_GENERATION], d[:HYDRO_GENERATION], d[:DEFICIT]
        tf, sp, of = d[:TURBINED_FLOW], d[:SPILLAGE], d[:OUTFLOW]
        net = isempty(lines) ? zeros(0, length(tau_k)) : d[:NET_EXCHANGE]
        inflow, storage = d[:INFLOW], d[:STORAGE]

        for k in eachindex(tau_k), (b, bus) in enumerate(buses)
            supply =
                sum(
                    tg[j, k] for (j, th) in enumerate(thermals) if th.bus_id == bus.id;
                    init = 0.0,
                ) +
                sum(
                    hg[j, k] for (j, h) in enumerate(hydros) if h.bus_id == bus.id;
                    init = 0.0,
                ) +
                sum(
                    net[l, k] for (l, ln) in enumerate(lines) if ln.target_bus_id == bus.id;
                    init = 0.0,
                ) - sum(
                    net[l, k] for (l, ln) in enumerate(lines) if ln.source_bus_id == bus.id;
                    init = 0.0,
                ) + def[b, k]
            load = __expected_load(scenarios.load, bus.id, node, names[k])
            check!(
                "load-balance",
                close(supply, load),
                () -> "$where, bus $(bus.id), block $k: supply $supply != load $load",
            )
            check!("bounds", def[b, k] >= -atol, () -> "$where: deficit $(def[b, k]) < 0")
        end

        for (j, h) in enumerate(hydros)
            upstream = [i for (i, u) in enumerate(hydros) if u.downstream_id == h.id]
            expected_out =
                storage[j].in +
                HM3_PER_M3S_HOUR * (
                    sum(tau_k) * inflow[j] -
                    sum(tau_k[k] * of[j, k] for k in eachindex(tau_k)) + sum(
                        tau_k[k] * of[i, k] for i in upstream for k in eachindex(tau_k);
                        init = 0.0,
                    )
                )
            check!(
                "water-balance",
                close(storage[j].out, expected_out),
                () ->
                    "$where, hydro $(h.id): storage out $(storage[j].out) != $expected_out",
            )
            for k in eachindex(tau_k)
                check!(
                    "water-balance",
                    close(of[j, k], tf[j, k] + sp[j, k]),
                    () -> "$where: outflow != turbined + spillage",
                )
                check!(
                    "water-balance",
                    close(hg[j, k], h.productivity * tf[j, k]),
                    () -> "$where: generation != productivity * turbined",
                )
                check!(
                    "bounds",
                    h.min_generation - atol <= hg[j, k] <= h.max_generation + atol &&
                        sp[j, k] >= -atol,
                    () ->
                        "$where, hydro $(h.id): generation $(hg[j, k]) / spillage $(sp[j, k]) out of bounds",
                )
            end
            check!(
                "bounds",
                h.min_storage - atol <= storage[j].out <= h.max_storage + atol,
                () -> "$where, hydro $(h.id): storage $(storage[j].out) out of bounds",
            )
            previous = t == 1 ? h.initial_storage : sim[t - 1][:STORAGE][j].out
            check!(
                "state-chaining",
                close(storage[j].in, previous),
                () -> "$where, hydro $(h.id): storage in $(storage[j].in) != $previous",
            )
        end

        for k in eachindex(tau_k)
            check!(
                "bounds",
                all(
                    th.min_generation - atol <= tg[j, k] <= th.max_generation + atol for
                    (j, th) in enumerate(thermals)
                ),
                () -> "$where: thermal generation out of bounds",
            )
            check!(
                "bounds",
                all(abs(net[l, k]) <= ln.capacity + atol for (l, ln) in enumerate(lines)),
                () -> "$where: exchange above line capacity",
            )
        end

        stage_cost = sum(
            tau_k[k] * (
                sum(th.cost * tg[j, k] for (j, th) in enumerate(thermals); init = 0.0) +
                sum(
                    bus.deficit_cost * def[b, k] for (b, bus) in enumerate(buses);
                    init = 0.0,
                ) +
                sum(
                    ln.exchange_penalty * abs(net[l, k]) for (l, ln) in enumerate(lines);
                    init = 0.0,
                ) +
                sum(
                    h.spillage_penalty * sp[j, k] for (j, h) in enumerate(hydros);
                    init = 0.0,
                )
            ) for k in eachindex(tau_k)
        )
        stage_objective = d[:stage_objective]
        future = d[:bellman_term]
        cost_tol = 1e-6 * max(1.0, abs(stage_cost)) + 1e-3
        check!(
            "stage-cost",
            abs(stage_objective - stage_cost) <= cost_tol,
            () -> "$where: stage objective $stage_objective != $stage_cost",
        )
        check!(
            "total-cost",
            isapprox(d[:TOTAL_COST], stage_objective + future; rtol = 1e-6, atol = 1e-3),
            () ->
                "$where: total $(d[:TOTAL_COST]) != stage + future $(stage_objective + future)",
        )
        t == length(sim) && check!(
            "final-future-cost",
            abs(future) <= 1e-6,
            () -> "$where: future cost $future at the last stage",
        )
    end
    return violations
end

"""
    __check_physics(study, artifact)

One `@test` per invariant: each passes when no simulated (series, stage, block) violates
it; a failure shows the first violations found.
"""
function __check_physics(study, artifact; kwargs...)
    return __test_violations(__physics_violations(study, artifact; kwargs...))
end

# Tests violations computed elsewhere (e.g. inside `@suppress`, which would hide the
# failure messages of tests run there).
function __test_violations(violations)
    @testset "physics-$name" for name in sort(collect(keys(violations)))
        @test violations[name] == String[]
    end
    return violations
end
