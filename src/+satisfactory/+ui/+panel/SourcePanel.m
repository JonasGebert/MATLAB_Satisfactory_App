classdef SourcePanel < handle
    % SOURCEPANEL  Vorwaertsmodus: was habe ich, was traegt das.
    %   Beantwortet die Ausgangsfrage direkt ("dieser Miner speist N Schmelzen")
    %   und kann die Node-Ausstattung als Obergrenze an den Ketten-Solver
    %   weiterreichen.
    %
    %   Rechnet ausschliesslich ueber satisfactory.model.* und liest
    %   ausschliesslich ueber satisfactory.data.Database.

    properties (SetAccess = private)
        Panel         matlab.ui.container.Panel
        Db            satisfactory.data.Database
        ResourceDrop  matlab.ui.control.DropDown
        PurityDrop    matlab.ui.control.DropDown
        CountField    matlab.ui.control.NumericEditField
        MinerDrop     matlab.ui.control.DropDown
        ClockField    matlab.ui.control.NumericEditField
        ConsumerDrop  matlab.ui.control.DropDown
        RateLabel     matlab.ui.control.Label
        PowerLabel    matlab.ui.control.Label
        BeltLabel     matlab.ui.control.Label
        NodeLabel     matlab.ui.control.Label
        FeedsLabel    matlab.ui.control.Label
        LimitLabel    matlab.ui.control.Label
        ApplyButton   matlab.ui.control.Button
        ClearButton   matlab.ui.control.Button
        OnApplyLimit  function_handle = @(~,~) []
        OnClearLimits function_handle = @() []
    end

    methods
        function obj = SourcePanel(parent, db, onApplyLimit, onClearLimits)
            arguments
                parent
                db satisfactory.data.Database
                onApplyLimit  (1,1) function_handle = @(~,~) []
                onClearLimits (1,1) function_handle = @() []
            end
            obj.Db = db;
            obj.OnApplyLimit  = onApplyLimit;
            obj.OnClearLimits = onClearLimits;
            obj.build(parent);
            obj.refresh();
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

        function r = extractionRate(obj)
            % EXTRACTIONRATE  Gesamtfoerderung der eingestellten Ausstattung.
            m = obj.Db.miner(string(obj.MinerDrop.Value));
            r = obj.CountField.Value * satisfactory.model.Extraction.rate( ...
                m.baseRatePerMinute, string(obj.PurityDrop.Value), obj.ClockField.Value);
        end

        function id = resourceId(obj)
            id = string(obj.ResourceDrop.Value);
        end

        function showLimits(obj, text)
            arguments
                obj
                text (1,1) string
            end
            obj.LimitLabel.Text = text;
        end
    end

    methods (Access = private)
        function build(obj, parent)
            obj.Panel = uipanel(parent, "Title", "Was ich habe");
            g = uigridlayout(obj.Panel, [13 2]);
            g.RowHeight   = repmat({24}, 1, 13);
            g.RowHeight{12} = 30;
            g.ColumnWidth = {110, '1x'};

            isMiner  = arrayfun(@(r) r.Extractor == "miner", obj.Db.Resources);
            mineable = obj.Db.Resources(isMiner);
            names = cell(1, numel(mineable));
            ids   = cell(1, numel(mineable));
            for k = 1:numel(mineable)
                it = obj.Db.item(mineable(k).Id);
                names{k} = char(it.NameDe);
                ids{k}   = char(mineable(k).Id);
            end

            obj.addLabel(g, 1, "Ressource");
            obj.ResourceDrop = uidropdown(g, "Items", names, "ItemsData", ids, ...
                "ValueChangedFcn", @(~,~) obj.refresh());
            obj.at(obj.ResourceDrop, 1);

            obj.addLabel(g, 2, "Reinheit");
            obj.PurityDrop = uidropdown(g, "Items", {'unrein','normal','rein'}, ...
                "ItemsData", {'impure','normal','pure'}, "Value", 'normal', ...
                "ValueChangedFcn", @(~,~) obj.refresh());
            obj.at(obj.PurityDrop, 2);

            obj.addLabel(g, 3, "Anzahl Nodes");
            obj.CountField = uieditfield(g, "numeric", "Value", 1, "Limits", [1 Inf], ...
                "RoundFractionalValues", "on", "ValueChangedFcn", @(~,~) obj.refresh());
            obj.at(obj.CountField, 3);

            obj.addLabel(g, 4, "Miner");
            obj.MinerDrop = uidropdown(g, "Items", {'Mk.1','Mk.2','Mk.3'}, ...
                "ItemsData", {'miner-mk1','miner-mk2','miner-mk3'}, ...
                "ValueChangedFcn", @(~,~) obj.refresh());
            obj.at(obj.MinerDrop, 4);

            obj.addLabel(g, 5, "Takt [%]");
            obj.ClockField = uieditfield(g, "numeric", "Value", 100, "Limits", [1 250], ...
                "ValueChangedFcn", @(~,~) obj.refresh());
            obj.at(obj.ClockField, 5);

            obj.addLabel(g, 6, "Verbraucht in");
            obj.ConsumerDrop = uidropdown(g, "Items", {'-'}, "ItemsData", {'-'}, ...
                "ValueChangedFcn", @(~,~) obj.refreshFeeds());
            obj.at(obj.ConsumerDrop, 6);

            obj.addLabel(g, 7,  "Foerderrate");
            obj.RateLabel = uilabel(g, "Text", "-");  obj.at(obj.RateLabel, 7);

            obj.addLabel(g, 8,  "Leistung");
            obj.PowerLabel = uilabel(g, "Text", "-"); obj.at(obj.PowerLabel, 8);

            obj.addLabel(g, 9,  "Band noetig");
            obj.BeltLabel = uilabel(g, "Text", "-");  obj.at(obj.BeltLabel, 9);

            obj.addLabel(g, 10, "Nodes (Karte)");
            obj.NodeLabel = uilabel(g, "Text", "-");  obj.at(obj.NodeLabel, 10);

            obj.addLabel(g, 11, "Speist");
            obj.FeedsLabel = uilabel(g, "Text", "-", "FontWeight", "bold");
            obj.at(obj.FeedsLabel, 11);

            obj.ApplyButton = uibutton(g, "Text", "Als Grenze uebernehmen", ...
                "ButtonPushedFcn", @(~,~) obj.applyLimit());
            obj.ApplyButton.Layout.Row = 12; obj.ApplyButton.Layout.Column = 1;

            obj.ClearButton = uibutton(g, "Text", "Grenzen leeren", ...
                "ButtonPushedFcn", @(~,~) obj.clearLimits());
            obj.ClearButton.Layout.Row = 12; obj.ClearButton.Layout.Column = 2;

            % Direkt in den Panel-Body legen waere ein Fehler: ein uipanel mit
            % uigridlayout darf keine Kinder daneben haben.
            obj.LimitLabel = uilabel(g, "Text", "Keine Grenzen gesetzt.");
            obj.LimitLabel.Layout.Row = 13;
            obj.LimitLabel.Layout.Column = [1 2];
        end

        function applyLimit(obj)
            f = obj.OnApplyLimit;
            f(obj.resourceId(), obj.extractionRate());
        end

        function clearLimits(obj)
            f = obj.OnClearLimits;
            f();
        end

        function at(~, control, row)
            control.Layout.Row = row;
            control.Layout.Column = 2;
        end

        function addLabel(~, g, row, text)
            l = uilabel(g, "Text", text);
            l.Layout.Row = row;
            l.Layout.Column = 1;
        end

        function refresh(obj)
            purity  = string(obj.PurityDrop.Value);
            m   = obj.Db.miner(string(obj.MinerDrop.Value));
            bld = obj.Db.building(string(obj.MinerDrop.Value));

            perMiner = satisfactory.model.Extraction.rate( ...
                m.baseRatePerMinute, purity, obj.ClockField.Value);
            total = obj.CountField.Value * perMiner;
            power = obj.CountField.Value * satisfactory.model.Extraction.power( ...
                bld.nominalPowerMW(), obj.ClockField.Value);

            capacities = [obj.Db.Belts.itemsPerMinute];
            tiers = struct("tier", num2cell([obj.Db.Belts.tier]), ...
                           "capacity", num2cell(capacities));
            % Der Bandengpass gilt je Miner - jeder hat genau einen Ausgang.
            tier = satisfactory.model.Logistics.requiredTier(perMiner, tiers);

            res = obj.Db.resource(obj.resourceId());
            obj.NodeLabel.Text = sprintf("%d unrein / %d normal / %d rein", ...
                res.nodeCount("impure"), res.nodeCount("normal"), res.nodeCount("pure"));

            obj.RateLabel.Text  = sprintf("%.6g Items/min  (%d x %.6g)", ...
                total, obj.CountField.Value, perMiner);
            obj.PowerLabel.Text = sprintf("%.6g MW", power);
            if isnan(tier)
                n = satisfactory.model.Logistics.parallelLines(perMiner, max(capacities));
                obj.BeltLabel.Text = sprintf("je Miner kein Band ausreichend - %d x Mk.6", n);
            else
                obj.BeltLabel.Text = sprintf("Mk.%d je Miner", tier);
            end

            obj.updateConsumers();
            obj.refreshFeeds();
        end

        function updateConsumers(obj)
            % Alle Rezepte, die diese Ressource als Zutat haben.
            id = obj.resourceId();
            hits = satisfactory.data.Recipe.empty(1, 0);
            for r = obj.Db.Recipes
                if any(string({r.Inputs.item}) == id)
                    hits(end+1) = r; %#ok<AGROW>
                end
            end
            labels = strings(1, numel(hits));
            for k = 1:numel(hits)
                b = obj.Db.building(hits(k).BuildingId);
                labels(k) = hits(k).NameDe + "  (" + b.NameDe + ")";
            end
            if isempty(hits)
                obj.ConsumerDrop.Items     = {'kein Rezept in der Datenbasis'};
                obj.ConsumerDrop.ItemsData = {'-'};
                return
            end
            [labels, order] = sort(labels);
            hits = hits(order);

            previous = string(obj.ConsumerDrop.Value);
            obj.ConsumerDrop.Items     = cellstr(labels);
            obj.ConsumerDrop.ItemsData = cellstr([hits.Id]);
            if any([hits.Id] == previous)
                obj.ConsumerDrop.Value = char(previous);
            end
        end

        function refreshFeeds(obj)
            % "Speist N Gebaeude" - die Antwort auf die Ausgangsfrage.
            id = obj.resourceId();
            if string(obj.ConsumerDrop.Value) == "-"
                it = obj.Db.item(id);
                obj.FeedsLabel.Text = "nichts - kein Rezept verbraucht " + it.NameDe;
                return
            end
            recipe = obj.Db.recipe(string(obj.ConsumerDrop.Value));
            bld    = obj.Db.building(recipe.BuildingId);

            rates = recipe.inputRates();
            need  = sum([rates(strcmp([rates.item], id)).rate]);
            if need <= 0
                obj.FeedsLabel.Text = "-";
                return
            end

            machines = obj.extractionRate() / need;
            out      = recipe.outputRates();
            product  = obj.Db.item(out(1).item);

            obj.FeedsLabel.Text = sprintf("%.4g x %s  ->  %.6g %s %s", ...
                machines, bld.NameDe, machines * out(1).rate, ...
                product.unit(), product.NameDe);
        end
    end
end
