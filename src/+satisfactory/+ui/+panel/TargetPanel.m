classdef TargetPanel < handle
    % TARGETPANEL  Rueckwaertsmodus: Zielitem und Zielrate eingeben.
    %   Rechnet selbst nichts. Beim Klick auf "Berechnen" ruft das Panel den
    %   Callback auf, den MainWindow im Konstruktor mitgegeben hat, und
    %   uebergibt die Anfrage als struct.

    properties (SetAccess = private)
        Panel         matlab.ui.container.Panel
        Db            satisfactory.data.Database
        ItemDrop      matlab.ui.control.DropDown
        RateField     matlab.ui.control.NumericEditField
        SloopField    matlab.ui.control.NumericEditField
        ObjectiveDrop matlab.ui.control.DropDown
        WeightDrop    matlab.ui.control.DropDown
        StrategyDrop  matlab.ui.control.DropDown
        AlternateList matlab.ui.control.ListBox
        ComputeButton matlab.ui.control.Button
        OnCompute     function_handle = @(~) []
    end

    methods
        function obj = TargetPanel(parent, db, onCompute)
            arguments
                parent
                db satisfactory.data.Database
                onCompute (1,1) function_handle
            end
            obj.Db = db;
            obj.OnCompute = onCompute;
            obj.build(parent);
        end

        function place(obj, row, col)
            arguments
                obj
                row (1,:) double
                col (1,:) double
            end
            obj.Panel.Layout.Row = row;
            obj.Panel.Layout.Column = col;
        end

        function req = request(obj)
            % REQUEST  Der aktuelle Formularinhalt als struct.
            req = struct( ...
                "demand", struct("item", string(obj.ItemDrop.Value), ...
                                 "ratePerMinute", obj.RateField.Value), ...
                "alternates",       obj.selectedAlternates(), ...
                "objective",        string(obj.ObjectiveDrop.Value), ...
                "weighting",        string(obj.WeightDrop.Value), ...
                "strategy",         string(obj.StrategyDrop.Value), ...
                "somersloopBudget", obj.SloopField.Value);
        end
    end

    methods (Access = private)
        function build(obj, parent)
            obj.Panel = uipanel(parent, "Title", "Ziel");
            g = uigridlayout(obj.Panel, [8 2]);
            g.RowHeight   = {26, 26, 26, 26, 26, 26, '1x', 32};
            g.ColumnWidth = {110, '1x'};

            [names, ids] = obj.producibleItems();

            obj.addLabel(g, 1, "Zielitem");
            obj.ItemDrop = uidropdown(g, "Items", names, "ItemsData", ids);
            obj.place1(obj.ItemDrop, 1);
            if any(strcmp(ids, 'reinforced-iron-plate'))
                obj.ItemDrop.Value = 'reinforced-iron-plate';
            end

            obj.addLabel(g, 2, "Rate [/min]");
            obj.RateField = uieditfield(g, "numeric", "Value", 5, "Limits", [0 Inf]);
            obj.place1(obj.RateField, 2);

            obj.addLabel(g, 3, "Somersloops");
            obj.SloopField = uieditfield(g, "numeric", "Value", 0, ...
                "Limits", [0 satisfactory.model.Constants.TOTAL_SOMERSLOOPS], ...
                "RoundFractionalValues", "on");
            obj.place1(obj.SloopField, 3);

            obj.addLabel(g, 4, "Ziel");
            obj.ObjectiveDrop = uidropdown(g, ...
                "Items", {'wenig Rohstoff', 'wenig Strom', 'wenig Gebaeude'}, ...
                "ItemsData", {'rawMaterial', 'power', 'buildings'});
            obj.place1(obj.ObjectiveDrop, 4);

            obj.addLabel(g, 5, "Gewichtung");
            obj.WeightDrop = uidropdown(g, ...
                "Items", {'nach Knappheit', 'alle gleich'}, ...
                "ItemsData", {'scarcity', 'equal'});
            obj.place1(obj.WeightDrop, 5);

            obj.addLabel(g, 6, "Verteilung");
            obj.StrategyDrop = uidropdown(g, ...
                "Items", {'gleichmaessig untertakten', 'volle plus Rest', 'wenige, uebertaktet'}, ...
                "ItemsData", {'even', 'fullPlusRemainder', 'minBuildings'});
            obj.place1(obj.StrategyDrop, 6);

            obj.addLabel(g, 7, "Alt-Rezepte");
            [altNames, altIds] = obj.alternateRecipes();
            obj.AlternateList = uilistbox(g, "Items", altNames, "ItemsData", altIds, ...
                "Multiselect", "on", "Value", {});
            obj.place1(obj.AlternateList, 7);

            obj.ComputeButton = uibutton(g, "Text", "Berechnen", ...
                "ButtonPushedFcn", @(~,~) obj.notifyCompute());
            obj.ComputeButton.Layout.Row = 8;
            obj.ComputeButton.Layout.Column = [1 2];
        end

        function notifyCompute(obj)
            % obj.OnCompute(arg) waere Indizierung der Property, kein Aufruf.
            % Function-Handles aus Properties immer erst in eine Variable holen.
            f = obj.OnCompute;
            f(obj.request());
        end

        function place1(~, control, row)
            control.Layout.Row = row;
            control.Layout.Column = 2;
        end

        function addLabel(~, g, row, text)
            l = uilabel(g, "Text", text);
            l.Layout.Row = row;
            l.Layout.Column = 1;
        end

        function [names, ids] = producibleItems(obj)
            all = string.empty(1, 0);
            for r = obj.Db.Recipes
                all = [all, string({r.Outputs.item})]; %#ok<AGROW>
            end
            all = unique(all);
            labels = strings(1, numel(all));
            for k = 1:numel(all)
                it = obj.Db.item(all(k));
                labels(k) = it.NameDe;
            end
            [labels, order] = sort(labels);
            all = all(order);
            names = cellstr(labels);
            ids   = cellstr(all);
        end

        function [names, ids] = alternateRecipes(obj)
            alts = obj.Db.Recipes([obj.Db.Recipes.Alternate]);
            labels = strings(1, numel(alts));
            for k = 1:numel(alts)
                labels(k) = alts(k).NameDe;
            end
            [labels, order] = sort(labels);
            alts = alts(order);
            names = cellstr(labels);
            ids   = cellstr([alts.Id]);
        end

        function a = selectedAlternates(obj)
            v = obj.AlternateList.Value;
            if isempty(v)
                a = string.empty(1, 0);
            else
                a = reshape(string(v), 1, []);
            end
        end
    end
end
