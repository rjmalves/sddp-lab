# Assembly of the 1dtoy subproblems: builds the model and checks, node by node, the
# coefficients, right-hand sides and bounds of the JuMP subproblems against values
# computed by hand from the case data (see test/variants.jl for the variants).
#
# 1dtoy: one bus (load 75, deficit cost 50), one hydro (productivity 1, storage [0, 100],
# generation [0, 60], spillage penalty 1), thermals UTE1/UTE2 ([0, 15], cost 5 / 10).
# Graph node 1 is the root; nodes 2-4 (Feb-Apr 2024) are the decision stages.

import SDDPlab: Engines
using HiGHS: HiGHS
using Suppressor

const JuMP = Engines.JuMP
const SDDP = Engines.SDDP

const ZETA = 0.0036

function __build_case(dir)
    study = @suppress SDDPlab.read_study(dir)
    model = @suppress SDDPlab.build(study, HiGHS.Optimizer)
    return study, model
end

__sp(model, node) = model.policy_graph[node].subproblem
__objective(model, node) = model.policy_graph[node].stage_objective
coef(con, var) = JuMP.normalized_coefficient(con, var)
obj(model, node, var) = JuMP.coefficient(__objective(model, node), var)

@testset "assembly-1dtoy" begin
    @testset "1dtoy" begin
        _, model = __build_case(example_dir)
        pg = model.policy_graph

        @testset "graph" begin
            @test sort(collect(keys(pg.nodes))) == [2, 3, 4]
            @test [(c.term, c.probability) for c in pg.root_children] == [(2, 1.0)]
            @test [(c.term, c.probability) for c in pg[2].children] == [(3, 1.0)]
            @test [(c.term, c.probability) for c in pg[3].children] == [(4, 1.0)]
            @test isempty(pg[4].children)
        end

        @testset "node-$node" for node in 2:4
            sp = __sp(model, node)
            h = TOY_NODE_HOURS[node]
            storage = sp[:STORAGE][1]
            turbined, spillage = sp[:TURBINED_FLOW][1, 1], sp[:SPILLAGE][1, 1]
            thermal = sp[:THERMAL_GENERATION]
            deficit = sp[:DEFICIT][1, 1]

            @testset "water-balance" begin
                hb = sp[:HYDRO_BALANCE][1]
                @test coef(hb, storage.out) ≈ 1.0
                @test coef(hb, storage.in) ≈ -1.0
                @test coef(hb, sp[:INFLOW][1]) ≈ -ZETA * h
                @test coef(hb, turbined) ≈ ZETA * h
                @test coef(hb, spillage) ≈ ZETA * h
                @test JuMP.normalized_rhs(hb) ≈ 0.0
            end

            @testset "load-balance" begin
                lb = sp[:LOAD_BALANCE][1, 1]
                @test JuMP.normalized_rhs(lb) ≈ 75.0
                @test coef(lb, turbined) ≈ 1.0      # productivity
                @test coef(lb, thermal[1, 1]) ≈ 1.0
                @test coef(lb, thermal[2, 1]) ≈ 1.0
                @test coef(lb, deficit) ≈ 1.0
                @test coef(lb, spillage) ≈ 0.0
            end

            @testset "bounds" begin
                @test JuMP.lower_bound(storage.out) == 0.0
                @test JuMP.upper_bound(storage.out) == 100.0
                @test JuMP.lower_bound(turbined) == 0.0
                @test JuMP.upper_bound(turbined) == 60.0
                @test JuMP.lower_bound(spillage) == 0.0
                @test JuMP.lower_bound(deficit) == 0.0
                @test all(JuMP.lower_bound(thermal[j, 1]) == 0.0 for j in 1:2)
                @test all(JuMP.upper_bound(thermal[j, 1]) == 15.0 for j in 1:2)
            end

            @testset "objective" begin
                @test obj(model, node, thermal[1, 1]) ≈ 5.0 * h
                @test obj(model, node, thermal[2, 1]) ≈ 10.0 * h
                @test obj(model, node, deficit) ≈ 50.0 * h
                @test obj(model, node, spillage) ≈ 1.0 * h
                @test obj(model, node, turbined) ≈ 0.0
                @test obj(model, node, storage.out) ≈ 0.0
            end
        end

        @testset "initial-storage" begin
            @test pg.initial_root_state == Dict(Symbol("STORAGE[1]") => 83.2222)
        end
    end

    @testset "two-buses-with-line" begin
        _, model = __build_case(
            __two_bus_toy(; load2 = 20.0, capacity = 30.0, penalty = 0.1)
        )
        for node in 2:4
            sp = __sp(model, node)
            h = TOY_NODE_HOURS[node]
            direct, reverse = sp[:DIRECT_EXCHANGE][1, 1], sp[:REVERSE_EXCHANGE][1, 1]
            source, target = sp[:LOAD_BALANCE][1, 1], sp[:LOAD_BALANCE][2, 1]
            @test JuMP.normalized_rhs(source) ≈ 75.0
            @test JuMP.normalized_rhs(target) ≈ 20.0
            # Line 1 -> 2: leaves bus 1, arrives at bus 2
            @test (coef(source, direct), coef(source, reverse)) == (-1.0, 1.0)
            @test (coef(target, direct), coef(target, reverse)) == (1.0, -1.0)
            # Bus 2 has no generation of its own: only its deficit and the line
            @test coef(target, sp[:THERMAL_GENERATION][1, 1]) == 0.0
            @test coef(target, sp[:TURBINED_FLOW][1, 1]) == 0.0
            @test coef(target, sp[:DEFICIT][2, 1]) == 1.0
            @test (JuMP.lower_bound(direct), JuMP.upper_bound(direct)) == (0.0, 30.0)
            @test (JuMP.lower_bound(reverse), JuMP.upper_bound(reverse)) == (0.0, 30.0)
            @test obj(model, node, direct) ≈ 0.1 * h
            @test obj(model, node, reverse) ≈ 0.1 * h
            @test obj(model, node, sp[:DEFICIT][2, 1]) ≈ 50.0 * h
        end
    end

    @testset "parallel-blocks" begin
        _, model = __build_case(__blocks_toy())
        names = ["peak", "shoulder", "offpeak"]
        for node in 2:4
            sp = __sp(model, node)
            h = TOY_NODE_HOURS[node]
            tau_k = [h / 6, 2h / 6, 3h / 6]
            @test size(sp[:LOAD_BALANCE]) == (1, 3)
            @test [JuMP.normalized_rhs(sp[:LOAD_BALANCE][1, k]) for k in 1:3] ≈ [TOY_BLOCK_LOADS[n] for n in names]
            # One water balance per hydro; block k weighs tau_k / tau
            hb = sp[:HYDRO_BALANCE][1]
            @test coef(hb, sp[:INFLOW][1]) ≈ -ZETA * h
            @test [coef(hb, sp[:TURBINED_FLOW][1, k]) for k in 1:3] ≈ ZETA .* tau_k
            @test [obj(model, node, sp[:THERMAL_GENERATION][1, k]) for k in 1:3] ≈ 5.0 .* tau_k
            @test [obj(model, node, sp[:DEFICIT][1, k]) for k in 1:3] ≈ 50.0 .* tau_k
        end
    end

    @testset "per-stage-blocks" begin
        _, model = __build_case(__per_stage_blocks_toy(; block_loads = true))
        # node => (number of blocks, block hours, chronological)
        expected = Dict(
            2 => (2, [348.0, 348.0], false),
            3 => (2, [372.0, 372.0], true),
            4 => (3, [240.0, 240.0, 240.0], true),
        )
        @testset "node-$node" for node in 2:4
            sp = __sp(model, node)
            K, tau_k, chronological = expected[node]
            @test size(sp[:LOAD_BALANCE]) == (1, K)
            # Block k of every stage has load 60 + 10k (see __per_stage_blocks_toy)
            @test [JuMP.normalized_rhs(sp[:LOAD_BALANCE][1, k]) for k in 1:K] ≈ [60.0 + 10.0 * k for k in 1:K]
            hb = sp[:HYDRO_BALANCE]
            if chronological
                # One balance per block: inflow and outflow of block k over tau_k hours
                @test size(hb) == (1, K)
                @test [coef(hb[1, k], sp[:INFLOW][1]) for k in 1:K] ≈ -ZETA .* tau_k
                @test [coef(hb[1, k], sp[:TURBINED_FLOW][1, k]) for k in 1:K] ≈ ZETA .* tau_k
                @test sum(-coef(hb[1, k], sp[:INFLOW][1]) for k in 1:K) ≈
                    ZETA * TOY_NODE_HOURS[node]
            else
                @test length(hb) == 1
                @test coef(hb[1], sp[:INFLOW][1]) ≈ -ZETA * sum(tau_k)
            end
        end
    end

    @testset "per-stage-blocks-node-load" begin
        # Without a `block` column, every block gets the node's load
        _, model = __build_case(__per_stage_blocks_toy(; block_loads = false))
        @test all(
            JuMP.normalized_rhs(c) ≈ 75.0 for node in 2:4 for
            c in __sp(model, node)[:LOAD_BALANCE]
        )
    end

    @testset "autoscaling" begin
        # Same study and SAA seed, built with and without scaling
        study = @suppress SDDPlab.read_study(example_dir)
        with_scaling(mode) = SDDPlab.Study(
            study.inputs,
            Engines.SDDPEngine(
                Engines.SDDPPolicyTaskDefinition(
                    Engines.Convergence(1, 1, [Engines.IterationLimit(1)]),
                    Engines.Expectation(),
                    Engines.Serial(),
                    Engines.DefaultSampling(),
                    Engines.DefaultDuality(),
                    Engines.DefaultForwardPassStrategy(),
                    Engines.SingleCut(),
                    mode,
                    Engines.TrainingLogConfig("", 1, false, 1),
                ),
                Engines.SDDPSimulationTaskDefinition(
                    1, Engines.Serial(), Engines.DefaultSampling()
                ),
                Engines.DiagnosticsConfig(false, 1e6, 1e10),
                Engines.SolverConfig("HiGHS", Dict{String,Any}()),
                Engines.InflowNone(),
                nothing,
                Engines.DebugConfig(false, Any[], "mof", false, 60.0),
            ),
        )
        plain = @suppress SDDPlab.build(with_scaling(Engines.NoScaling()), HiGHS.Optimizer)
        scaled = @suppress SDDPlab.build(
            with_scaling(Engines.AutoScaling()), HiGHS.Optimizer
        )
        s_flow = Engines.get_scaling_factor(scaled.scaling, Engines.FLOW_SCALE)
        s_gen = Engines.get_scaling_factor(scaled.scaling, Engines.HYDRO_GENERATION)
        @test s_flow > 1.0
        @test s_gen > 1.0

        @testset "node-$node" for node in 2:4
            # Every opening of the inflow, not only one of them, is in flow units
            plain_terms = [n.term for n in plain.policy_graph[node].noise_terms]
            scaled_terms = [n.term for n in scaled.policy_graph[node].noise_terms]
            @test length(scaled_terms) == length(plain_terms) > 1
            @test all(scaled_terms .≈ plain_terms ./ s_flow)

            # The load balance right-hand side is in generation units
            @test JuMP.normalized_rhs(__sp(scaled, node)[:LOAD_BALANCE][1, 1]) ≈
                75.0 / s_gen
        end
    end
end
