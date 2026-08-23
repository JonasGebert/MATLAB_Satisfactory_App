classdef tUserInterface < matlab.unittest.TestCase
    % Rauchtest fuer die UI.
    %   Fangen soll dieser Test die Fehlerklasse, die sich nur beim Oeffnen des
    %   Fensters zeigt: Layout-Zuweisungen, Items/ItemsData im falschen Typ,
    %   Callbacks, die nichts ausloesen.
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
            % Loest den Callback eines Bedienelements aus, so wie es ein Klick tut.
            f = control.ValueChangedFcn;
            f(control, []);
        end

        function push(~, button)
            f = button.ButtonPushedFcn;
            f(button, []);
        end
    end

    methods (Test)
        % --- Fenster und Vorwaertsmodus --------------------------------
        function windowOpens(tc)
            tc.verifyTrue(isvalid(tc.App.Figure));
            tc.verifyEqual(string(tc.App.Figure.Name), "Satisfactory Produktionsplaner");
        end

        function defaultsShowMk1OnNormalNode(tc)
            p = tc.App.SourcePanel;
            tc.verifyTrue(contains(string(p.RateLabel.Text),  "60 Items/min"));
            tc.verifyEqual(string(p.PowerLabel.Text), "5 MW");
            tc.verifyTrue(contains(string(p.BeltLabel.Text), "Mk.1"));
        end

        function pureNodeWithMk3NeedsMk4Belt(tc)
            % 480/min passen exakt auf Band Mk.4 - docs/GAME_MECHANICS.md#13
            p = tc.App.SourcePanel;
            p.MinerDrop.Value  = 'miner-mk3';
            p.PurityDrop.Value = 'pure';
            tc.fire(p.MinerDrop);

            tc.verifyTrue(contains(string(p.RateLabel.Text), "480 Items/min"));
            tc.verifyEqual(string(p.PowerLabel.Text), "45 MW");
            tc.verifyTrue(contains(string(p.BeltLabel.Text), "Mk.4"));
        end

        function severalNodesMultiplyTheRateButNotTheBelt(tc)
            % Drei reine Nodes mit Mk.3: 1440/min gesamt, aber je Miner 480 -
            % der Bandengpass gilt pro Ausgang, nicht fuer die Summe.
            p = tc.App.SourcePanel;
            p.MinerDrop.Value  = 'miner-mk3';
            p.PurityDrop.Value = 'pure';
            p.CountField.Value = 3;
            tc.fire(p.CountField);

            tc.verifyTrue(contains(string(p.RateLabel.Text), "1440 Items/min"));
            tc.verifyTrue(contains(string(p.BeltLabel.Text), "Mk.4"));
            tc.verifyEqual(p.extractionRate(), 1440, "AbsTol", 1e-9);
        end

        function feedsLabelAnswersTheOriginalQuestion(tc)
            % "Ein Miner Mk.1 auf einem normalen Eisen-Node - wie viele Schmelzen?"
            p = tc.App.SourcePanel;
            p.ConsumerDrop.Value = 'iron-ingot';
            tc.fire(p.ConsumerDrop);

            tc.verifyTrue(contains(string(p.FeedsLabel.Text), "2 x Schmelze"));
            tc.verifyTrue(contains(string(p.FeedsLabel.Text), "60"));
        end

        function nodeCountsFollowTheChosenResource(tc)
            p = tc.App.SourcePanel;
            p.ResourceDrop.Value = 'iron-ore';
            tc.fire(p.ResourceDrop);
            tc.verifyTrue(contains(string(p.NodeLabel.Text), "39 unrein"));
            tc.verifyTrue(contains(string(p.NodeLabel.Text), "46 rein"));
        end

        function resourceWithoutRecipeIsHandledGracefully(tc)
            % Uran hat in der Datenbasis noch kein Rezept - das darf nicht knallen.
            p = tc.App.SourcePanel;
            p.ResourceDrop.Value = 'uranium';
            tc.fire(p.ResourceDrop);
            tc.verifyTrue(contains(string(p.FeedsLabel.Text), "kein Rezept"));
        end

        function resourceDropdownListsOnlyMineables(tc)
            p = tc.App.SourcePanel;
            ids = string(p.ResourceDrop.ItemsData);
            tc.verifyFalse(any(ids == "water"));
            tc.verifyFalse(any(ids == "crude-oil"));
            tc.verifyFalse(any(ids == "nitrogen-gas"));
            tc.verifyTrue(any(ids == "iron-ore"));
        end

        % --- Die Bruecke zwischen beiden Modi --------------------------
        function nodeLimitReachesTheSolver(tc)
            tc.assumeTrue(satisfactory.solve.LpSolver.isAvailable());
            src = tc.App.SourcePanel;
            src.ResourceDrop.Value = 'iron-ore';
            src.MinerDrop.Value    = 'miner-mk1';
            src.PurityDrop.Value   = 'normal';
            src.CountField.Value   = 1;
            tc.fire(src.CountField);
            tc.push(src.ApplyButton);

            tc.verifyEqual(numel(tc.App.NodeLimits), 1);
            tc.verifyEqual(tc.App.NodeLimits.ratePerMinute, 60, "AbsTol", 1e-9);
            tc.verifyTrue(contains(string(src.LimitLabel.Text), "Eisenerz"));

            % 30 Barren/min brauchen 30 Erz - passt unter die Grenze von 60.
            tgt = tc.App.TargetPanel;
            tgt.ItemDrop.Value  = 'iron-ingot';
            tgt.RateField.Value = 30;
            tc.App.compute(tgt.request());
            tc.verifyEqual(tc.App.LastResult.rawRate("iron-ore"), 30, "AbsTol", 1e-6);

            % 90 Barren/min braeuchten 90 Erz - das gibt der eine Node nicht her.
            tgt.RateField.Value = 90;
            tc.App.compute(tgt.request());
            tc.verifyEqual(string(tc.App.ResultPanel.Summary.Text), "Keine Loesung");
            tc.verifyTrue(any(contains(string(tc.App.ResultPanel.Messages.Value), ...
                "Node-Obergrenze")));
        end

        function applyingTwiceReplacesInsteadOfAdding(tc)
            src = tc.App.SourcePanel;
            tc.push(src.ApplyButton);
            src.CountField.Value = 4;
            tc.fire(src.CountField);
            tc.push(src.ApplyButton);

            tc.verifyEqual(numel(tc.App.NodeLimits), 1, ...
                "Zweimal Klicken darf die Grenze nicht verdoppeln.");
            tc.verifyEqual(tc.App.NodeLimits.ratePerMinute, 240, "AbsTol", 1e-9);
        end

        function clearingLimitsRestoresTheUnboundedProblem(tc)
            tc.assumeTrue(satisfactory.solve.LpSolver.isAvailable());
            src = tc.App.SourcePanel;
            tc.push(src.ApplyButton);
            tc.push(src.ClearButton);
            tc.verifyEmpty(tc.App.NodeLimits);
            tc.verifyTrue(contains(string(src.LimitLabel.Text), "Keine Grenzen"));

            tgt = tc.App.TargetPanel;
            tgt.ItemDrop.Value  = 'iron-ingot';
            tgt.RateField.Value = 90;
            tc.App.compute(tgt.request());
            tc.verifyEqual(tc.App.LastResult.rawRate("iron-ore"), 90, "AbsTol", 1e-6);
        end

        % --- Rueckwaertsmodus ------------------------------------------
        function targetPanelComputesTheChain(tc)
            tc.assumeTrue(satisfactory.solve.LpSolver.isAvailable());
            p = tc.App.TargetPanel;
            p.ItemDrop.Value  = 'reinforced-iron-plate';
            p.RateField.Value = 5;
            tc.App.compute(p.request());

            r = tc.App.LastResult;
            tc.verifyEqual(r.rawRate("iron-ore"), 60, "AbsTol", 1e-6);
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
            tc.verifyEqual(string(tc.App.ResultPanel.ExportButton.Enable), "off");
        end

        % --- Excel-Export ----------------------------------------------
        function exportWritesFourSheets(tc)
            tc.assumeTrue(satisfactory.solve.LpSolver.isAvailable());
            p = tc.App.TargetPanel;
            p.ItemDrop.Value  = 'plastic';
            p.RateField.Value = 20;
            tc.App.compute(p.request());
            tc.verifyEqual(string(tc.App.ResultPanel.ExportButton.Enable), "on");

            file = string(tempname) + ".xlsx";
            tc.addTeardown(@() tUserInterface.removeIfPresent(file));
            tc.App.ResultPanel.exportTo(file);

            tc.verifyTrue(isfile(file));
            names = string(sheetnames(file));
            tc.verifyTrue(all(ismember(["Gebaeude" "Rohstoffe" "Nebenprodukte" "Hinweise"], names)));

            gebaeude = readtable(file, "Sheet", "Gebaeude");
            tc.verifyEqual(height(gebaeude), numel(tc.App.LastResult.Buildings));

            % Das Nebenprodukt aus dem Kunststoffrezept muss im Export auftauchen -
            % mit Name UND Rate. Kein Teilstring-Raten: der Name kommt aus der
            % Datenbasis, sonst prueft der Test meine Tippfehler statt den Export.
            neben = readtable(file, "Sheet", "Nebenprodukte", "TextType", "string");
            r  = tc.App.LastResult;
            it = tc.App.Db.item(r.Byproducts(1).item);
            row = neben(neben.Nebenprodukt == it.NameDe, :);
            tc.verifyEqual(height(row), 1, ...
                "Nebenprodukt " + it.NameDe + " fehlt im Export.");
            tc.verifyEqual(row.ProMinute(1), r.Byproducts(1).ratePerMinute, "AbsTol", 1e-6);
            tc.verifyEqual(row.ProMinute(1), 10, "AbsTol", 1e-6);
        end

        function exportWithoutResultIsRejected(tc)
            panel = tc.App.ResultPanel;
            tc.verifyError(@() panel.exportTo(string(tempname) + ".xlsx"), ...
                "satisfactory:ui:nothingToExport");
        end
    end

    methods (Static)
        function removeIfPresent(file)
            if isfile(file)
                delete(file);
            end
        end
    end
end
