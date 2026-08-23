classdef ProblemBuilder
    % PROBLEMBUILDER  Baut aus Datenbasis und Anfrage die LP-Matrizen.
    %   Formulierung siehe docs/ARCHITECTURE.md#der-solver.
    %
    %   Eine Spalte ist ein Paar aus Rezept und Somersloop-Zahl. Ein Rezept in
    %   einem Gebaeude mit 2 Slots ergibt drei Spalten: 0, 1 und 2 Sloops, mit
    %   entsprechend verstaerktem Ausgang bei unveraendertem Eingang.
    %   Warum das ins LP gehoert und der Takt nicht:
    %   docs/adr/0003-takt-ausserhalb-des-lp.md
    %
    %   Variablenvektor z:
    %     x_c  Maschinen-Aequivalente je Spalte, 100 %% Takt   (nColumns)
    %     e_i  Rohfoerderung je Rohstoff  [Items/min]          (nRaw)
    %     s_i  Senke je Item              [Items/min]          (nItems)
    %
    %   Gleichungen:  S*x + E*e - s = d
    %   Ungleichung:  sum(sloopsProMaschine .* x) <= Sloop-Budget

    properties (SetAccess = private)
        Db           satisfactory.data.Database
        Recipes      (1,:) satisfactory.data.Recipe
        RecipeIds    (1,:) string   % je Rezept
        ItemIds      (1,:) string
        RawIds       (1,:) string
        ColumnRecipe (1,:) double   % Index in Recipes je Spalte
        ColumnSloops (1,:) double   % Sloops je Spalte
    end

    methods
        function obj = ProblemBuilder(db, recipeIds)
            arguments
                db satisfactory.data.Database
                recipeIds (1,:) string = string.empty(1, 0)
            end
            obj.Db = db;

            if isempty(recipeIds)
                enabled   = db.enabledRecipes();
                recipeIds = [enabled.Id];
            end
            obj.RecipeIds = recipeIds;
            obj.Recipes = arrayfun(@(id) db.recipe(id), recipeIds);

            ids = string.empty(1, 0);
            for r = obj.Recipes
                ids = [ids, string({r.Inputs.item}), string({r.Outputs.item})]; %#ok<AGROW>
            end
            obj.ItemIds = unique(ids, "stable");
            obj.RawIds  = obj.ItemIds(arrayfun(@(i) db.isRaw(i), obj.ItemIds));

            % Spalten aufspannen: je Rezept eine je moeglicher Sloop-Zahl.
            colRecipe = [];
            colSloops = [];
            for j = 1:numel(obj.Recipes)
                b = db.building(obj.Recipes(j).BuildingId);
                for k = 0:b.SomersloopSlots
                    colRecipe(end+1) = j; %#ok<AGROW>
                    colSloops(end+1) = k; %#ok<AGROW>
                end
            end
            obj.ColumnRecipe = colRecipe;
            obj.ColumnSloops = colSloops;
        end

        function a = amplification(obj, column)
            % AMPLIFICATION  Ausgabefaktor einer Spalte: 1 + belegt/gesamt.
            arguments
                obj
                column (1,1) double
            end
            j = obj.ColumnRecipe(column);
            b = obj.Db.building(obj.Recipes(j).BuildingId);
            a = satisfactory.model.Somersloop.outputFactor( ...
                obj.ColumnSloops(column), b.SomersloopSlots);
        end

        function S = stoichiometry(obj)
            % STOICHIOMETRY  Matrix (Items x Spalten), Netto-Rate je Maschine
            %   bei 100 %% Takt in Items/min. Negativ = Verbrauch.
            nI = numel(obj.ItemIds);
            nC = numel(obj.ColumnRecipe);
            S = zeros(nI, nC);

            for c = 1:nC
                r   = obj.Recipes(obj.ColumnRecipe(c));
                amp = obj.amplification(c);
                in  = r.inputRates();
                out = r.outputRates();

                for k = 1:numel(in)
                    row = find(obj.ItemIds == in(k).item, 1);
                    S(row, c) = S(row, c) - in(k).rate;
                end
                for k = 1:numel(out)
                    row = find(obj.ItemIds == out(k).item, 1);
                    S(row, c) = S(row, c) + out(k).rate * amp;
                end
            end
        end

        function p = build(obj, demand, options)
            % BUILD  Liefert ein struct mit f, A, b, Aeq, beq, lb, ub fuer linprog.
            arguments
                obj
                demand (1,:) struct                     % Felder: item, ratePerMinute
                options.Objective (1,1) string ...
                    {mustBeMember(options.Objective, ["rawMaterial" "power" "buildings"])} = "rawMaterial"
                options.Weighting (1,1) string ...
                    {mustBeMember(options.Weighting, ["scarcity" "equal"])} = "scarcity"
                options.NodeLimits (1,:) struct = struct([])
                options.SomersloopBudget (1,1) double {mustBeNonnegative} = 0
            end

            nC   = numel(obj.ColumnRecipe);
            nI   = numel(obj.ItemIds);
            nRaw = numel(obj.RawIds);
            nVar = nC + nRaw + nI;

            S = obj.stoichiometry();

            E = zeros(nI, nRaw);
            for k = 1:nRaw
                E(obj.ItemIds == obj.RawIds(k), k) = 1;
            end

            Aeq = [S, E, -eye(nI)];
            beq = obj.demandVector(demand);

            % Sloop-Budget als einzelne Ungleichungszeile.
            A = zeros(1, nVar);
            A(1:nC) = obj.ColumnSloops;
            bIneq = options.SomersloopBudget;

            lb = zeros(nVar, 1);
            ub = inf(nVar, 1);
            ub(nC + (1:nRaw)) = obj.extractionLimits(options.NodeLimits);

            f = zeros(nVar, 1);
            switch options.Objective
                case "rawMaterial"
                    f(nC + (1:nRaw)) = obj.rawWeights(options.Weighting);
                case "power"
                    f(1:nC) = obj.columnPower();
                case "buildings"
                    f(1:nC) = 1;
            end

            p = struct( ...
                "f", f, "A", A, "b", bIneq, "Aeq", Aeq, "beq", beq, "lb", lb, "ub", ub, ...
                "nColumns", nC, "nRaw", nRaw, "nItems", nI, ...
                "columnRecipeIds", {obj.RecipeIds(obj.ColumnRecipe)}, ...
                "columnSloops",    {obj.ColumnSloops}, ...
                "itemIds",         {obj.ItemIds}, ...
                "rawIds",          {obj.RawIds}, ...
                "objective",       options.Objective, ...
                "weighting",       options.Weighting, ...
                "somersloopBudget", options.SomersloopBudget);
        end
    end

    methods (Access = private)
        function d = demandVector(obj, demand)
            d = zeros(numel(obj.ItemIds), 1);
            for k = 1:numel(demand)
                id  = string(demand(k).item);
                row = find(obj.ItemIds == id, 1);
                if isempty(row)
                    error("satisfactory:solve:unreachableItem", ...
                        "Kein Rezept in der Auswahl stellt '%s' her. " + ...
                        "Fehlt ein Alt-Rezept in der Freischaltung?", id);
                end
                d(row) = d(row) + demand(k).ratePerMinute;
            end
        end

        function ub = extractionLimits(obj, nodeLimits)
            ub = inf(numel(obj.RawIds), 1);
            for k = 1:numel(nodeLimits)
                row = find(obj.RawIds == string(nodeLimits(k).item), 1);
                if ~isempty(row)
                    ub(row) = nodeLimits(k).ratePerMinute;
                end
            end
        end

        function w = rawWeights(obj, weighting)
            % RAWWEIGHTS  Kosten je Rohstoffeinheit.
            %   "equal"    - jede Einheit zaehlt gleich. Ehrlich, aber blind:
            %                1 Uran waere so viel wert wie 1 Kalkstein.
            %   "scarcity" - Gewicht = groesste Kartenkapazitaet der beteiligten
            %                Rohstoffe geteilt durch die eigene. Rohstoffe ohne
            %                Kapazitaetsgrenze - praktisch nur Wasser - zaehlen 0.
            n = numel(obj.RawIds);
            w = ones(n, 1);
            if weighting == "equal"
                return
            end

            capacity = nan(n, 1);
            for k = 1:n
                res = obj.Db.resource(obj.RawIds(k));
                if ~isempty(res.MaxRatePerMinute)
                    capacity(k) = res.MaxRatePerMinute;
                end
            end

            known = ~isnan(capacity);
            if ~any(known)
                return
            end
            reference = max(capacity(known));
            w(known)  = reference ./ capacity(known);
            w(~known) = 0;
        end

        function p = columnPower(obj)
            % COLUMNPOWER  Basisleistung je Spalte, inklusive Sloop-Faktor^2.
            nC = numel(obj.ColumnRecipe);
            p = zeros(nC, 1);
            for c = 1:nC
                r = obj.Recipes(obj.ColumnRecipe(c));
                b = obj.Db.building(r.BuildingId);
                amp = obj.amplification(c);
                p(c) = b.nominalPowerMW() * amp^2;
            end
        end
    end
end
