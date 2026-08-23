classdef Planner
    % PLANNER  Orchestriert eine Kettenberechnung.
    %   Datenbasis -> ProblemBuilder -> LpSolver -> SolveResult.
    %
    %   Beispiel:
    %     db = satisfactory.data.Database.instance();
    %     d  = struct("item", "reinforced-iron-plate", "ratePerMinute", 5);
    %     r  = satisfactory.solve.Planner.plan(db, d);
    %     disp(r.buildingTable())
    %
    %   Das Ergebnis ist in Maschinen-Aequivalenten bei 100 %% Takt. Ganze
    %   Gebaeude und Taktraten verteilt erst solve.Clocking -
    %   siehe docs/adr/0003-takt-ausserhalb-des-lp.md.

    properties (Constant, Access = private)
        TOLERANCE = 1e-9   % alles darunter ist Rundungsrauschen von linprog
    end

    methods (Static)
        function result = plan(db, demand, options)
            arguments
                db satisfactory.data.Database
                demand (1,:) struct
                options.Alternates (1,:) string = string.empty(1, 0)
                options.Recipes    (1,:) string = string.empty(1, 0)
                options.Objective  (1,1) string ...
                    {mustBeMember(options.Objective, ["rawMaterial" "power" "buildings"])} = "rawMaterial"
                options.Weighting  (1,1) string ...
                    {mustBeMember(options.Weighting, ["scarcity" "equal"])} = "scarcity"
                options.NodeLimits (1,:) struct = struct([])
                options.SomersloopBudget (1,1) double {mustBeNonnegative} = 0
            end

            recipeIds = options.Recipes;
            if isempty(recipeIds)
                enabled   = db.enabledRecipes(options.Alternates);
                recipeIds = [enabled.Id];
            end

            builder = satisfactory.solve.ProblemBuilder(db, recipeIds);
            problem = builder.build(demand, ...
                "Objective",        options.Objective, ...
                "Weighting",        options.Weighting, ...
                "NodeLimits",       options.NodeLimits, ...
                "SomersloopBudget", options.SomersloopBudget);

            solution = satisfactory.solve.LpSolver.solve(problem);
            result   = satisfactory.solve.Planner.assemble(db, problem, solution);
        end
    end

    methods (Static, Access = private)
        function result = assemble(db, problem, solution)
            tol = satisfactory.solve.Planner.TOLERANCE;
            result = satisfactory.solve.SolveResult();
            result.Objective        = problem.objective;
            result.SomersloopBudget = problem.somersloopBudget;
            result.SomersloopsUsed  = solution.somersloopsUsed;

            % Gebaeude
            used = find(solution.machines > tol);
            buildings = struct("buildingId", {}, "recipeId", {}, "count", {}, ...
                               "clockPercent", {}, "sloops", {});
            totalPower = 0;
            for k = 1:numel(used)
                c = used(k);
                r = db.recipe(problem.columnRecipeIds(c));
                b = db.building(r.BuildingId);
                sloops = problem.columnSloops(c);
                amp = satisfactory.model.Somersloop.outputFactor(sloops, b.SomersloopSlots);

                buildings(end+1) = struct( ...
                    "buildingId",   b.Id, ...
                    "recipeId",     r.Id, ...
                    "count",        solution.machines(c), ...
                    "clockPercent", 100, ...
                    "sloops",       sloops); %#ok<AGROW>
                totalPower = totalPower + solution.machines(c) * b.nominalPowerMW() * amp^2;
            end
            % struct("a",{}) ist 0x0 - eine (1,:)-Property nimmt das nicht an.
            result.Buildings = reshape(buildings, 1, []);
            result.TotalPowerMW = totalPower;

            % Rohstoffe - Extraktorleistung ist hier bewusst nicht enthalten,
            % die haengt an Node-Reinheit und Miner-Stufe (Vorwaertsmodus).
            raw = struct("item", {}, "ratePerMinute", {});
            for k = 1:problem.nRaw
                if solution.extraction(k) > tol
                    raw(end+1) = struct("item", problem.rawIds(k), ...
                        "ratePerMinute", solution.extraction(k)); %#ok<AGROW>
                end
            end
            result.RawInputs = reshape(raw, 1, []);

            % Ueberschuesse, die abgefuehrt werden muessen
            by = struct("item", {}, "ratePerMinute", {}, "sinkRequired", {});
            for k = 1:problem.nItems
                if solution.sinks(k) > tol
                    id = problem.itemIds(k);
                    by(end+1) = struct("item", id, ...
                        "ratePerMinute", solution.sinks(k), ...
                        "sinkRequired", true); %#ok<AGROW>
                    it = db.item(id);
                    result = result.addWarning(sprintf( ...
                        "%s faellt mit %.4g %s als Ueberschuss an und muss abgefuehrt werden - sonst steht die Kette.", ...
                        it.NameDe, solution.sinks(k), it.unit()));
                end
            end
            result.Byproducts = reshape(by, 1, []);
        end
    end
end
