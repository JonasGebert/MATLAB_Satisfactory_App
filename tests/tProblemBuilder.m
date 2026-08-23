classdef tProblemBuilder < matlab.unittest.TestCase
    % Aufbau der LP-Matrizen. Braucht keine Optimization Toolbox.
    %   Eine Spalte ist ein Paar aus Rezept und Somersloop-Zahl.

    properties
        Db satisfactory.data.Database
    end

    methods (TestClassSetup)
        function loadDb(tc)
            tc.Db = satisfactory.data.Database(satisfactory.data.Database.defaultDataDir());
        end
    end

    methods (Test)
        function singleRecipeGivesOneColumnPerSloopCount(tc)
            % Eisenbarren in der Schmelze: 1 Slot -> zwei Spalten, 0 und 1 Sloop.
            pb = satisfactory.solve.ProblemBuilder(tc.Db, "iron-ingot");
            tc.verifyEqual(pb.ItemIds, ["iron-ore", "iron-ingot"]);
            tc.verifyEqual(pb.RawIds,  "iron-ore");
            tc.verifyEqual(pb.ColumnSloops, [0 1]);

            S = pb.stoichiometry();
            tc.verifyEqual(size(S), [2 2]);
            tc.verifyEqual(S(:, 1), [-30; 30], "AbsTol", 1e-9);
        end

        function somersloopAmplifiesOutputButNotInput(tc)
            % Der ganze Punkt der Verstaerkung: gleicher Eingang, doppelter Ausgang.
            pb = satisfactory.solve.ProblemBuilder(tc.Db, "iron-ingot");
            S  = pb.stoichiometry();
            tc.verifyEqual(S(:, 2), [-30; 60], "AbsTol", 1e-9);
            tc.verifyEqual(pb.amplification(2), 2, "AbsTol", 1e-12);
        end

        function slotCountDeterminesColumnCount(tc)
            % Assembler hat 2 Slots -> 3 Spalten mit Faktor 1, 1.5, 2.
            pb = satisfactory.solve.ProblemBuilder(tc.Db, "motor");
            tc.verifyEqual(pb.ColumnSloops, [0 1 2]);
            tc.verifyEqual(arrayfun(@(c) pb.amplification(c), 1:3), [1 1.5 2], "AbsTol", 1e-12);
        end

        function byproductGetsItsOwnRow(tc)
            % Kunststoff ohne Sloops: -30 Rohoel, +20 Kunststoff, +10 Restprodukt
            pb = satisfactory.solve.ProblemBuilder(tc.Db, "plastic");
            S  = pb.stoichiometry();
            tc.verifyEqual(S(pb.ItemIds == "crude-oil", 1),         -30, "AbsTol", 1e-9);
            tc.verifyEqual(S(pb.ItemIds == "plastic", 1),            20, "AbsTol", 1e-9);
            tc.verifyEqual(S(pb.ItemIds == "heavy-oil-residue", 1),  10, "AbsTol", 1e-9);
        end

        function sharedItemNettedInOneRow(tc)
            % Aluminiumschrott verbraucht kein Wasser, liefert aber welches.
            pb = satisfactory.solve.ProblemBuilder(tc.Db, "aluminum-scrap");
            S  = pb.stoichiometry();
            tc.verifyEqual(sum(pb.ItemIds == "water"), 1);
            tc.verifyEqual(S(pb.ItemIds == "water", 1), 120, "AbsTol", 1e-9);
        end

        function problemHasExpectedShape(tc)
            pb = satisfactory.solve.ProblemBuilder(tc.Db, ["iron-ingot", "iron-plate"]);
            d  = struct("item", "iron-plate", "ratePerMinute", 20);
            p  = pb.build(d);

            nC = 4;   % zwei Rezepte, je 1 Sloop-Slot -> je zwei Spalten
            nI = numel(pb.ItemIds); nRaw = numel(pb.RawIds);
            tc.verifyEqual(p.nColumns, nC);
            tc.verifyEqual(size(p.Aeq), [nI, nC + nRaw + nI]);
            tc.verifyEqual(numel(p.f),  nC + nRaw + nI);
            tc.verifyEqual(sum(p.beq),  20, "AbsTol", 1e-9);
            tc.verifyTrue(all(p.lb == 0));
        end

        function budgetRowCountsSloopsPerColumn(tc)
            pb = satisfactory.solve.ProblemBuilder(tc.Db, ["iron-ingot", "motor"]);
            p  = pb.build(struct("item", "iron-ingot", "ratePerMinute", 30), ...
                "SomersloopBudget", 4);
            tc.verifyEqual(p.A(1:p.nColumns), [0 1 0 1 2], "AbsTol", 1e-12);
            tc.verifyEqual(p.b, 4);
            % Der Senken- und Rohstoffteil der Zeile bleibt null.
            tc.verifyTrue(all(p.A(p.nColumns+1:end) == 0));
        end

        function defaultBudgetIsZero(tc)
            pb = satisfactory.solve.ProblemBuilder(tc.Db, "iron-ingot");
            p  = pb.build(struct("item", "iron-ingot", "ratePerMinute", 30));
            tc.verifyEqual(p.b, 0);
        end

        function scarcityWeightsFollowNodeCapacity(tc)
            % Eisen hat die groesste Kartenkapazitaet und bekommt Gewicht 1.
            pb = satisfactory.solve.ProblemBuilder(tc.Db, ...
                ["iron-ingot", "steel-ingot", "concrete"]);
            p  = pb.build(struct("item", "steel-ingot", "ratePerMinute", 45));

            wIron = p.f(p.nColumns + find(p.rawIds == "iron-ore"));
            wCoal = p.f(p.nColumns + find(p.rawIds == "coal"));
            wLime = p.f(p.nColumns + find(p.rawIds == "limestone"));

            tc.verifyEqual(wIron, 1, "AbsTol", 1e-9);
            tc.verifyEqual(wCoal, 92100 / 42300, "AbsTol", 1e-6);
            tc.verifyEqual(wLime, 92100 / 69300, "AbsTol", 1e-6);
            tc.verifyTrue(wCoal > wLime, "Kohle ist knapper als Kalkstein.");
        end

        function waterIsFreeUnderScarcityWeighting(tc)
            pb = satisfactory.solve.ProblemBuilder(tc.Db, "alt-pure-iron-ingot");
            p  = pb.build(struct("item", "iron-ingot", "ratePerMinute", 65));
            tc.verifyEqual(p.f(p.nColumns + find(p.rawIds == "water")), 0, "AbsTol", 1e-12);
        end

        function equalWeightingIgnoresScarcity(tc)
            pb = satisfactory.solve.ProblemBuilder(tc.Db, ["iron-ingot", "steel-ingot"]);
            p  = pb.build(struct("item", "steel-ingot", "ratePerMinute", 45), ...
                "Weighting", "equal");
            tc.verifyTrue(all(p.f(p.nColumns + (1:p.nRaw)) == 1));
        end

        function powerObjectiveIncludesSloopFactorSquared(tc)
            % Schmelze 4 MW, mit einem Sloop das Vierfache.
            pb = satisfactory.solve.ProblemBuilder(tc.Db, "iron-ingot");
            p  = pb.build(struct("item", "iron-ingot", "ratePerMinute", 30), ...
                "Objective", "power");
            tc.verifyEqual(p.f(1), 4,  "AbsTol", 1e-9);
            tc.verifyEqual(p.f(2), 16, "AbsTol", 1e-9);
        end

        function nodeLimitLandsInUpperBound(tc)
            pb = satisfactory.solve.ProblemBuilder(tc.Db, "iron-ingot");
            p  = pb.build(struct("item", "iron-ingot", "ratePerMinute", 30), ...
                "NodeLimits", struct("item", "iron-ore", "ratePerMinute", 120));
            tc.verifyEqual(p.ub(p.nColumns + find(p.rawIds == "iron-ore")), 120);
        end

        function unreachableItemFailsEarly(tc)
            pb = satisfactory.solve.ProblemBuilder(tc.Db, "iron-ingot");
            tc.verifyError(@() pb.build(struct("item", "motor", "ratePerMinute", 5)), ...
                "satisfactory:solve:unreachableItem");
        end

        function defaultUsesAllStandardRecipes(tc)
            pb = satisfactory.solve.ProblemBuilder(tc.Db);
            std = tc.Db.enabledRecipes();
            tc.verifyEqual(numel(pb.Recipes), numel(std));
            tc.verifyFalse(any([pb.Recipes.Alternate]));
            tc.verifyGreaterThan(numel(pb.ColumnSloops), numel(pb.Recipes));
        end
    end
end
