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
