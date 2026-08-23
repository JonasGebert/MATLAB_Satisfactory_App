classdef tUserInterface < matlab.unittest.TestCase
    % Rauchtest fuer die UI.
    %   Fangen soll dieser Test genau die Klasse Fehler, die sich nur beim
    %   Oeffnen des Fensters zeigt: falsche Layout-Zuweisungen, Dependent-
    %   Properties ohne Setter, Items/ItemsData im falschen Typ.
    %   Wird uebersprungen, wenn keine Anzeige verfuegbar ist.

    properties
        App satisfactory.ui.MainWindow
    end

    methods (TestMethodSetup)
        function openWindow(tc)
            tc.assumeTrue(usejava('desktop'), ...
                "Kein MATLAB-Desktop - UI-Rauchtest uebersprungen.");
            tc.App = satisfactory.ui.MainWindow();
            tc.addTeardown(@() delete(tc.App));
        end
    end

    methods (Access = private)
        function fire(~, control)
            % Loest den ValueChangedFcn eines Bedienelements aus, so wie es ein
            % Klick tun wuerde.
            f = control.ValueChangedFcn;
            f(control, []);
        end
    end

    methods (Test)
        function windowOpens(tc)
            tc.verifyTrue(isvalid(tc.App.Figure));
            tc.verifyEqual(string(tc.App.Figure.Name), "Satisfactory Produktionsplaner");
        end

        function defaultsShowMk1OnNormalNode(tc)
            % Miner Mk.1, normal, 100 % -> 60 Items/min, 5 MW, Band Mk.1
            p = tc.App.SourcePanel;
            tc.verifyEqual(string(p.RateLabel.Text),  "60 Items/min");
            tc.verifyEqual(string(p.PowerLabel.Text), "5 MW");
            tc.verifyEqual(string(p.BeltLabel.Text),  "Mk.1");
        end

        function pureNodeWithMk3NeedsMk4Belt(tc)
            % Der Fall aus docs/GAME_MECHANICS.md#13: 480/min passen exakt auf Mk.4.
            p = tc.App.SourcePanel;
            p.MinerDrop.Value  = 'miner-mk3';
            p.PurityDrop.Value = 'pure';
            tc.fire(p.MinerDrop);

            tc.verifyEqual(string(p.RateLabel.Text), "480 Items/min");
            tc.verifyEqual(string(p.PowerLabel.Text), "45 MW");
            tc.verifyEqual(string(p.BeltLabel.Text), "Mk.4");
        end

        function overclockedMk3ExceedsEveryBelt(tc)
            % 480 * 2.5 = 1200/min - passt gerade noch auf Mk.6.
            p = tc.App.SourcePanel;
            p.MinerDrop.Value  = 'miner-mk3';
            p.PurityDrop.Value = 'pure';
            p.ClockField.Value = 250;
            tc.fire(p.ClockField);

            tc.verifyEqual(string(p.RateLabel.Text), "1200 Items/min");
            tc.verifyEqual(string(p.BeltLabel.Text), "Mk.6");
            % 45 MW * 2.5^1.321928 = 151.1 MW
            tc.verifyTrue(startsWith(string(p.PowerLabel.Text), "151"));
        end

        function nodeCountsFollowTheChosenResource(tc)
            p = tc.App.SourcePanel;
            p.ResourceDrop.Value = 'iron-ore';
            tc.fire(p.ResourceDrop);
            tc.verifyTrue(contains(string(p.NodeLabel.Text), "39 unrein"));
            tc.verifyTrue(contains(string(p.NodeLabel.Text), "46 rein"));

            p.ResourceDrop.Value = 'uranium';
            tc.fire(p.ResourceDrop);
            tc.verifyTrue(contains(string(p.NodeLabel.Text), "3 unrein"));
        end

        function targetPanelComputesTheChain(tc)
            tc.assumeTrue(satisfactory.solve.LpSolver.isAvailable(), ...
                "Ohne linprog kein Ketten-Solver.");
            p = tc.App.TargetPanel;
            p.ItemDrop.Value  = 'reinforced-iron-plate';
            p.RateField.Value = 5;
            tc.App.compute(p.request());

            r = tc.App.LastResult;
            tc.verifyEqual(r.rawRate("iron-ore"), 60, "AbsTol", 1e-6);
            % Nach der Taktverteilung stehen ganze Gebaeude in der Tabelle.
            counts = [r.Buildings.count];
            tc.verifyEqual(counts, round(counts));
            tc.verifyEqual(sum(counts), 8);

            data = tc.App.ResultPanel.Table.Data;
            tc.verifyEqual(height(data), numel(r.Buildings));
            tc.verifyTrue(contains(string(tc.App.ResultPanel.Summary.Text), "8 Gebaeude"));
            tc.verifyTrue(contains(string(tc.App.ResultPanel.RawLabel.Text), "Eisenerz"));
        end

        function alternateSelectionReachesTheSolver(tc)
            tc.assumeTrue(satisfactory.solve.LpSolver.isAvailable());
            p = tc.App.TargetPanel;
            p.ItemDrop.Value  = 'iron-ingot';
            p.RateField.Value = 30;
            p.AlternateList.Value = {'alt-pure-iron-ingot'};
            tc.App.compute(p.request());

            r = tc.App.LastResult;
            tc.verifyEqual(r.recipeIds(), "alt-pure-iron-ingot");
            tc.verifyEqual(r.rawRate("iron-ore"), 30 * 7 / 13, "AbsTol", 1e-6);
        end

        function somersloopFieldReachesTheSolver(tc)
            tc.assumeTrue(satisfactory.solve.LpSolver.isAvailable());
            p = tc.App.TargetPanel;
            p.ItemDrop.Value   = 'iron-ingot';
            p.RateField.Value  = 30;
            p.SloopField.Value = 1;
            tc.App.compute(p.request());

            r = tc.App.LastResult;
            tc.verifyEqual(r.rawRate("iron-ore"), 15, "AbsTol", 1e-6);
            tc.verifyEqual(r.Buildings.sloops, 1);
            tc.verifyTrue(contains(string(tc.App.ResultPanel.Summary.Text), "Somersloops"));
        end

        function failedRequestLandsInTheWindowNotTheConsole(tc)
            tc.assumeTrue(satisfactory.solve.LpSolver.isAvailable());
            req = tc.App.TargetPanel.request();
            req.demand.item = "gibt-es-nicht";
            tc.App.compute(req);

            tc.verifyEqual(string(tc.App.ResultPanel.Summary.Text), "Keine Loesung");
            tc.verifyNotEmpty(tc.App.ResultPanel.Messages.Value);
        end

        function resourceDropdownListsOnlyMineables(tc)
            % Wasser und Rohoel haben keinen Miner und duerfen hier nicht auftauchen.
            p = tc.App.SourcePanel;
            ids = string(p.ResourceDrop.ItemsData);
            tc.verifyEqual(numel(ids), 10);
            tc.verifyFalse(any(ids == "water"));
            tc.verifyFalse(any(ids == "crude-oil"));
            tc.verifyTrue(any(ids == "iron-ore"));
        end
    end
end
