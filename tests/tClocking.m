classdef tClocking < matlab.unittest.TestCase
    % Verteilung gebrochener Maschinen-Aequivalente auf ganze Gebaeude.

    properties
        Db satisfactory.data.Database
    end

    methods (TestClassSetup)
        function loadDb(tc)
            tc.Db = satisfactory.data.Database(satisfactory.data.Database.defaultDataDir());
        end
    end

    methods (Test)
        function evenSpreadsAcrossCeiling(tc)
            d = satisfactory.model.ClockSpeed.distribute(1.5, "even");
            tc.verifyEqual(numel(d), 1);
            tc.verifyEqual(d.count, 2);
            tc.verifyEqual(d.clockPercent, 75, "AbsTol", 1e-9);
        end

        function evenLeavesWholeNumbersAlone(tc)
            d = satisfactory.model.ClockSpeed.distribute(3, "even");
            tc.verifyEqual(d.count, 3);
            tc.verifyEqual(d.clockPercent, 100, "AbsTol", 1e-9);
        end

        function fullPlusRemainderSplitsInTwoGroups(tc)
            d = satisfactory.model.ClockSpeed.distribute(1.5, "fullPlusRemainder");
            tc.verifyEqual(numel(d), 2);
            tc.verifyEqual([d.count], [1 1]);
            tc.verifyEqual([d.clockPercent], [100 50], "AbsTol", 1e-9);
        end

        function fractionUnderOneHasNoFullGroup(tc)
            d = satisfactory.model.ClockSpeed.distribute(0.4615384615, "fullPlusRemainder");
            tc.verifyEqual(numel(d), 1);
            tc.verifyEqual(d.count, 1);
            tc.verifyEqual(d.clockPercent, 46.15384615, "AbsTol", 1e-6);
        end

        function minBuildingsUsesOverclocking(tc)
            % 7 Maschinen passen auf 3 Gebaeude bei 233.33 %
            d = satisfactory.model.ClockSpeed.distribute(7, "minBuildings");
            tc.verifyEqual(d.count, 3);
            tc.verifyEqual(d.clockPercent, 700/3, "AbsTol", 1e-9);
            tc.verifyLessThanOrEqual(d.clockPercent, ...
                satisfactory.model.Constants.MAX_CLOCK_PERCENT);
        end

        function throughputIsPreservedByEveryStrategy(tc)
            % Die Invariante: sum(count * clock/100) == Maschinen-Aequivalente.
            for x = [0.4615, 1, 1.5, 3.7, 7, 12.25]
                for strat = ["even", "fullPlusRemainder", "minBuildings"]
                    d = satisfactory.model.ClockSpeed.distribute(x, strat);
                    total = sum([d.count] .* [d.clockPercent]) / 100;
                    tc.verifyEqual(total, x, "AbsTol", 1e-9, ...
                        sprintf("Strategie %s bei x=%g verliert Durchsatz.", strat, x));
                end
            end
        end

        function beltBottleneckIsFlagged(tc)
            % Konstruktor mit Stahlschraube (260/min), 1 Sloop, 250 %:
            % 260 * 2 * 2.5 = 1300 Items/min aus einem Ausgang - kein Band traegt das.
            r = satisfactory.solve.SolveResult();
            r.Buildings = struct("buildingId", "constructor", "recipeId", "alt-steel-screw", ...
                "count", 2.5, "clockPercent", 100, "sloops", 1);
            c = satisfactory.solve.Clocking.apply(tc.Db, r, "Strategy", "minBuildings");

            tc.verifyEqual(c.Buildings.count, 1);
            tc.verifyEqual(c.Buildings.clockPercent, 250, "AbsTol", 1e-9);
            tc.verifyTrue(any(contains(c.Warnings, "schnellste Band")), ...
                "Der Bandengpass muss gemeldet werden.");
        end

        function underclockingLowersPower(tc)
            % 5 VEP/min: 7 Maschinen-Aequivalente, 39 MW bei 100 %.
            tc.assumeTrue(satisfactory.solve.LpSolver.isAvailable());
            d = struct("item", "reinforced-iron-plate", "ratePerMinute", 5);
            r = satisfactory.solve.Planner.plan(tc.Db, d);
            tc.verifyEqual(r.TotalPowerMW, 39, "AbsTol", 1e-6);

            clocked = satisfactory.solve.Clocking.apply(tc.Db, r, "Strategy", "even");
            tc.verifyLessThan(clocked.TotalPowerMW, 39);
            % 2*4 + 2*4*0.75^e + 2*4*0.75^e + 4 + 15
            expected = 8 + 16 * 0.75^satisfactory.model.Constants.POWER_EXPONENT + 4 + 15;
            tc.verifyEqual(clocked.TotalPowerMW, expected, "AbsTol", 1e-6);
        end

        function everyBuildingCountIsWholeAfterClocking(tc)
            tc.assumeTrue(satisfactory.solve.LpSolver.isAvailable());
            d = struct("item", "reinforced-iron-plate", "ratePerMinute", 5);
            r = satisfactory.solve.Planner.plan(tc.Db, d);
            clocked = satisfactory.solve.Clocking.apply(tc.Db, r);

            counts = [clocked.Buildings.count];
            tc.verifyEqual(counts, round(counts), ...
                "Nach der Taktverteilung darf keine gebrochene Gebaeudezahl mehr stehen.");
            tc.verifyEqual(sum(counts), 8);   % 2 + 2 + 1 + 2 + 1
        end

        function roundingUpCanOverspendTheSloopBudget(tc)
            % Der ehrliche Bruch im Verfahren: das LP darf 0.25 Maschinen mit
            % einem Sloop bestuecken, im Spiel steckt der Sloop ganz drin.
            tc.assumeTrue(satisfactory.solve.LpSolver.isAvailable());
            d = struct("item", "iron-plate", "ratePerMinute", 20);
            r = satisfactory.solve.Planner.plan(tc.Db, d, "SomersloopBudget", 1);
            tc.verifyEqual(r.SomersloopsUsed, 0.75, "AbsTol", 1e-6);

            c = satisfactory.solve.Clocking.apply(tc.Db, r);
            tc.verifyEqual(c.SomersloopsUsed, 2, "AbsTol", 1e-9);
            tc.verifyTrue(any(contains(c.Warnings, "Somersloops")), ...
                "Die Ueberschreitung muss gemeldet werden, nicht verschwiegen.");
        end

        function sloopsSurviveTheClockingStep(tc)
            tc.assumeTrue(satisfactory.solve.LpSolver.isAvailable());
            d = struct("item", "iron-ingot", "ratePerMinute", 30);
            r = satisfactory.solve.Planner.plan(tc.Db, d, "SomersloopBudget", 1);
            c = satisfactory.solve.Clocking.apply(tc.Db, r);
            tc.verifyEqual(c.Buildings.sloops, 1);
            tc.verifyEqual(c.Buildings.count, 1);
            tc.verifyEqual(c.Buildings.clockPercent, 50, "AbsTol", 1e-9);
            % 4 MW * Sloopfaktor 4 * 0.5^1.321928 = 4 * 4 * 0.4 = 6.4 MW
            tc.verifyEqual(c.TotalPowerMW, 6.4, "AbsTol", 1e-3);
        end
    end
end
