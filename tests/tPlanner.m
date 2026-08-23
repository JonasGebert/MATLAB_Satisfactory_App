classdef tPlanner < matlab.unittest.TestCase
    % Ende-zu-Ende: Zielrate rein, Gebaeudeliste raus.
    %   Sollwerte sind von Hand nachgerechnet und stehen im jeweiligen Kommentar.
    %   Wird uebersprungen, wenn linprog fehlt.

    properties
        Db satisfactory.data.Database
    end

    methods (TestClassSetup)
        function loadDb(tc)
            tc.assumeTrue(satisfactory.solve.LpSolver.isAvailable(), ...
                "Optimization Toolbox fehlt - Solver-Tests uebersprungen.");
            tc.Db = satisfactory.data.Database(satisfactory.data.Database.defaultDataDir());
        end
    end

    methods (Access = private)
        function r = plan(tc, itemId, rate, varargin)
            d = struct("item", itemId, "ratePerMinute", rate);
            r = satisfactory.solve.Planner.plan(tc.Db, d, varargin{:});
        end
    end

    methods (Test)
        function oneSmelterForThirtyIngots(tc)
            r = tc.plan("iron-ingot", 30);
            tc.verifyEqual(numel(r.Buildings), 1);
            tc.verifyEqual(r.Buildings.recipeId, "iron-ingot");
            tc.verifyEqual(r.Buildings.count, 1, "AbsTol", 1e-9);
            tc.verifyEqual(r.rawRate("iron-ore"), 30, "AbsTol", 1e-9);
            % Schmelze zieht 4 MW
            tc.verifyEqual(r.TotalPowerMW, 4, "AbsTol", 1e-9);
        end

        function ironPlateChainPullsSmelterAlong(tc)
            % 20 Platten/min -> 1 Konstruktor (20/min) -> 30 Barren/min -> 1 Schmelze
            r = tc.plan("iron-plate", 20);
            tc.verifyEqual(numel(r.Buildings), 2);
            tc.verifyEqual(sort(r.recipeIds()), ["iron-ingot", "iron-plate"]);
            tc.verifyEqual(r.rawRate("iron-ore"), 30, "AbsTol", 1e-9);
            tc.verifyEqual(r.totalMachines(), 2, "AbsTol", 1e-9);
        end

        function reinforcedIronPlateNeedsSixtyOre(tc)
            % 5 VEP/min brauchen 30 Platten/min und 60 Schrauben/min.
            %   Platten:  1.5 Konstruktoren, 45 Barren/min
            %   Schrauben:1.5 Konstruktoren, 15 Staebe/min
            %   Staebe:   1.0 Konstruktor,   15 Barren/min
            %   Barren:   2.0 Schmelzen  ->  60 Erz/min
            r = tc.plan("reinforced-iron-plate", 5);

            tc.verifyEqual(r.rawRate("iron-ore"), 60, "AbsTol", 1e-9);
            tc.verifyEqual(sort(r.recipeIds()), ...
                ["iron-ingot", "iron-plate", "iron-rod", "reinforced-iron-plate", "screw"]);
            tc.verifyEqual(r.totalMachines(), 1 + 1.5 + 1.5 + 1 + 2, "AbsTol", 1e-9);
        end

        function byproductShowsUpAsSurplusWithWarning(tc)
            % Kunststoff-Standardrezept: 30 Rohoel -> 20 Kunststoff + 10 Restprodukt.
            % Rezeptauswahl bewusst eingeschraenkt, sonst ist die Entsorgung des
            % Restprodukts kostenneutral mehrdeutig.
            r = tc.plan("plastic", 20, "Recipes", "plastic");

            tc.verifyEqual(r.rawRate("crude-oil"), 30, "AbsTol", 1e-9);
            tc.verifyEqual(numel(r.Byproducts), 1);
            tc.verifyEqual(r.Byproducts.item, "heavy-oil-residue");
            tc.verifyEqual(r.Byproducts.ratePerMinute, 10, "AbsTol", 1e-9);
            tc.verifyNotEmpty(r.Warnings);
            tc.verifyTrue(contains(r.Warnings(1), "abgefuehrt"));
        end

        function alternateRecipeCutsOreDemand(tc)
            % Reiner Eisenbarren: 7 Erz + 4 Wasser -> 13 Barren.
            % 30 Barren/min brauchen damit 30*7/13 = 16.1538 Erz/min statt 30.
            % Wasser kostet unter Knappheitsgewichtung nichts, also gewinnt er.
            r = tc.plan("iron-ingot", 30, "Alternates", "alt-pure-iron-ingot");

            tc.verifyEqual(r.recipeIds(), "alt-pure-iron-ingot");
            tc.verifyEqual(r.rawRate("iron-ore"), 30 * 7 / 13, "AbsTol", 1e-6);
            tc.verifyEqual(r.rawRate("water"),    30 * 4 / 13, "AbsTol", 1e-6);
        end

        function weightingFlipsTheChosenRecipe(tc)
            % Quarzkristall, 22.5/min, nur die beiden Rezepte im Rennen:
            %   Standard:  5 Rohquarz -> 3 Kristall  =>  37.5 Rohquarz
            %   Fused:    25 Rohquarz + 12 Kohle -> 18 Kristall
            %             =>  31.25 Rohquarz + 15 Kohle
            % Gleichgewichtet gewinnt der Standard (37.5 < 46.25 Einheiten).
            % Nach Knappheit gewinnt Fused: Rohquarz hat nur 13500/min auf der
            % Karte, Kohle 42300/min - der Tausch von 6.25 Quarz gegen 15 Kohle
            % lohnt sich. Genau dafuer ist die Gewichtung da.
            only = ["quartz-crystal", "alt-fused-quartz-crystal"];

            scarce = tc.plan("quartz-crystal", 22.5, "Recipes", only);
            equal  = tc.plan("quartz-crystal", 22.5, "Recipes", only, "Weighting", "equal");

            tc.verifyEqual(scarce.recipeIds(), "alt-fused-quartz-crystal");
            tc.verifyEqual(equal.recipeIds(),  "quartz-crystal");

            tc.verifyEqual(scarce.rawRate("raw-quartz"), 31.25, "AbsTol", 1e-6);
            tc.verifyEqual(scarce.rawRate("coal"),       15,    "AbsTol", 1e-6);
            tc.verifyEqual(equal.rawRate("raw-quartz"),  37.5,  "AbsTol", 1e-6);
            tc.verifyEqual(equal.rawRate("coal"),        0,     "AbsTol", 1e-6);
        end

        function somersloopHalvesOreForIngots(tc)
            % Schmelze hat 1 Slot. Mit einem Sloop macht sie aus 30 Erz 60 Barren,
            % also braucht man fuer 30 Barren nur noch eine halbe Maschine.
            r0 = tc.plan("iron-ingot", 30);
            r1 = tc.plan("iron-ingot", 30, "SomersloopBudget", 1);

            tc.verifyEqual(r0.rawRate("iron-ore"), 30, "AbsTol", 1e-6);
            tc.verifyEqual(r1.rawRate("iron-ore"), 15, "AbsTol", 1e-6);
            tc.verifyEqual(r1.Buildings.sloops, 1);
            tc.verifyEqual(r1.Buildings.count, 0.5, "AbsTol", 1e-9);
            tc.verifyEqual(r1.SomersloopsUsed, 0.5, "AbsTol", 1e-6);
            % Doppelter Ausgang kostet vierfache Leistung: 0.5 Maschinen * 4 MW * 4
            tc.verifyEqual(r1.TotalPowerMW, 8, "AbsTol", 1e-6);
        end

        function sloopsCascadeThroughTheChain(tc)
            % 20 Platten/min: der Solver besloopt beide Stufen und kommt mit
            % 7.5 Erz/min statt 30 aus - Faktor 4 ueber zwei Stufen.
            r = tc.plan("iron-plate", 20, "SomersloopBudget", 1);
            tc.verifyEqual(r.rawRate("iron-ore"), 7.5, "AbsTol", 1e-6);
            tc.verifyEqual(r.SomersloopsUsed, 0.75, "AbsTol", 1e-6);
            tc.verifyTrue(all([r.Buildings.sloops] == 1));
        end

        function zeroBudgetLeavesTheOldAnswerUntouched(tc)
            % Regressionsschutz: ohne Budget darf sich nichts geaendert haben.
            r = tc.plan("reinforced-iron-plate", 5);
            tc.verifyEqual(r.rawRate("iron-ore"), 60, "AbsTol", 1e-6);
            tc.verifyEqual(r.SomersloopsUsed, 0, "AbsTol", 1e-9);
            tc.verifyTrue(all([r.Buildings.sloops] == 0));
        end

        function objectiveBuildingsCountsMachines(tc)
            r = tc.plan("reinforced-iron-plate", 5, "Objective", "buildings");
            tc.verifyEqual(r.Objective, "buildings");
            tc.verifyEqual(r.totalMachines(), 7, "AbsTol", 1e-6);
        end

        function objectivePowerIsConsistentWithBuildings(tc)
            r = tc.plan("reinforced-iron-plate", 5, "Objective", "power");
            % 2 Schmelzen a 4 MW + 4 Konstruktoren a 4 MW + 1 Assembler a 15 MW
            tc.verifyEqual(r.TotalPowerMW, 2*4 + 4*4 + 1*15, "AbsTol", 1e-6);
        end

        function batteryChainUsesSulfurAndBauxite(tc)
            % 20 Batterien/min ueber Mixer, Schwefelsaeure und Aluminiumgehaeuse.
            r = tc.plan("battery", 20);
            tc.verifyEqual(r.rawRate("sulfur"),      50,  "AbsTol", 1e-6);
            tc.verifyEqual(r.rawRate("bauxite"),     70,  "AbsTol", 1e-6);
            tc.verifyEqual(r.rawRate("coal"),        15,  "AbsTol", 1e-6);
            tc.verifyEqual(r.rawRate("raw-quartz"),   5,  "AbsTol", 1e-6);
            tc.verifyEqual(r.rawRate("water"),       110, "AbsTol", 1e-6);
        end

        function heavyModularFrameNeedsFourHundredEightyOre(tc)
            r = tc.plan("heavy-modular-frame", 2);
            tc.verifyEqual(r.rawRate("iron-ore"),  480, "AbsTol", 1e-6);
            tc.verifyEqual(r.rawRate("coal"),      180, "AbsTol", 1e-6);
            tc.verifyEqual(r.rawRate("limestone"), 180, "AbsTol", 1e-6);
        end

        function turboMotorSolvesTheWholeLateGameChain(tc)
            % 31 Produktionsstufen von Erz bis Turbomotor - der Fall, an dem sich
            % zeigt, ob die Datenbasis traegt.
            r = tc.plan("turbo-motor", 1);
            tc.verifyGreaterThan(numel(r.Buildings), 25);
            tc.verifyEqual(r.rawRate("nitrogen-gas"), 100, "AbsTol", 1e-6);
            tc.verifyEqual(r.rawRate("bauxite"),       88, "AbsTol", 1e-6);
            tc.verifyEqual(r.rawRate("coal"),          80, "AbsTol", 1e-6);
            tc.verifyEqual(r.rawRate("crude-oil"),    144, "AbsTol", 1e-6);
            tc.verifyEqual(r.rawRate("iron-ore"),     156, "AbsTol", 1e-6);
            tc.verifyEqual(r.rawRate("raw-quartz"),    74, "AbsTol", 1e-6);
        end

        function alternatesCutTheTurboMotorBill(tc)
            % Mit allen Alt-Rezepten sucht sich der Solver den guenstigeren Weg.
            alts = tc.Db.Recipes([tc.Db.Recipes.Alternate]);
            r = tc.plan("turbo-motor", 1, "Alternates", [alts.Id]);

            % Bewusst keine exakten Werte: unter mehreren gleich teuren Optima
            % darf linprog jedes waehlen, und Wasser kostet nichts, ist also
            % voellig unbestimmt. Geprueft wird nur, was zwingend gilt.
            tc.verifyTrue(any(startsWith(r.recipeIds(), "alt-")), ...
                "Mit freigeschalteten Alt-Rezepten muss mindestens eines gewaehlt werden.");
            tc.verifyLessThanOrEqual(r.rawRate("iron-ore"),     156 + 1e-6);
            tc.verifyLessThanOrEqual(r.rawRate("nitrogen-gas"), 100 + 1e-6);
        end

        function nitrogenIsAGasAndCountedInCubicMeters(tc)
            r = tc.plan("cooling-system", 6);
            tc.verifyEqual(r.rawRate("nitrogen-gas"), 150, "AbsTol", 1e-6);
            gas = tc.Db.item("nitrogen-gas");
            tc.verifyEqual(gas.unit(), "m^3/min");
        end

        function tooTightNodeLimitIsInfeasible(tc)
            d = struct("item", "iron-ingot", "ratePerMinute", 30);
            tc.verifyError(@() satisfactory.solve.Planner.plan(tc.Db, d, ...
                "NodeLimits", struct("item", "iron-ore", "ratePerMinute", 10)), ...
                "satisfactory:solve:infeasible");
        end

        function solutionSatisfiesMassBalance(tc)
            % Invariante: Aeq*z == beq. Faellt das, luegt die Gebaeudeliste.
            pb = satisfactory.solve.ProblemBuilder(tc.Db, ...
                ["iron-ingot", "iron-rod", "screw", "iron-plate", "reinforced-iron-plate"]);
            p  = pb.build(struct("item", "reinforced-iron-plate", "ratePerMinute", 5));
            s  = satisfactory.solve.LpSolver.solve(p);

            z = [s.machines; s.extraction; s.sinks];
            tc.verifyEqual(p.Aeq * z, p.beq, "AbsTol", 1e-6);
            tc.verifyTrue(all(z >= -1e-9), "Keine negativen Variablen erlaubt.");
        end
    end
end
