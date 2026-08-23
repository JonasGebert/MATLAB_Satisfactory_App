classdef SourcePanel < handle
    % SOURCEPANEL  Vorwaertsmodus: Ressource, Reinheit, Miner, Takt -> Rate, Strom, Band.
    %   Rechnet ausschliesslich ueber satisfactory.model.* und liest ausschliesslich
    %   ueber satisfactory.data.Database - keine Spielzahl und kein Dateizugriff hier.

    properties (SetAccess = private)
        Panel        matlab.ui.container.Panel
        Db           satisfactory.data.Database
        ResourceDrop matlab.ui.control.DropDown
        PurityDrop   matlab.ui.control.DropDown
        MinerDrop    matlab.ui.control.DropDown
        ClockField   matlab.ui.control.NumericEditField
        RateLabel    matlab.ui.control.Label
        PowerLabel   matlab.ui.control.Label
        BeltLabel    matlab.ui.control.Label
        NodeLabel    matlab.ui.control.Label
    end

    methods
        function obj = SourcePanel(parent, db)
            arguments
                parent
                db satisfactory.data.Database
            end
            obj.Db = db;
            obj.build(parent);
            obj.refresh();
        end

        function place(obj, row, col)
            % PLACE  Setzt das Panel in die Zelle des Eltern-Grids.
            %   Bewusst eine Methode statt einer Dependent-Property "Layout":
            %   obj.Panel.Layout.Row = 1 waere von aussen ein Get-Modify-Set auf
            %   die Property, und MATLAB verlangt dafuer einen Setter.
            arguments
                obj
                row (1,:) double
                col (1,:) double
            end
            obj.Panel.Layout.Row = row;
            obj.Panel.Layout.Column = col;
        end
    end

    methods (Access = private)
        function build(obj, parent)
            obj.Panel = uipanel(parent, "Title", "Foerderung");
            g = uigridlayout(obj.Panel, [9 2]);
            g.RowHeight   = repmat({26}, 1, 9);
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

            uilabel(g, "Text", "Ressource");
            obj.ResourceDrop = uidropdown(g, "Items", names, "ItemsData", ids, ...
                "ValueChangedFcn", @(~,~) obj.refresh());

            uilabel(g, "Text", "Reinheit");
            obj.PurityDrop = uidropdown(g, ...
                "Items", {'unrein', 'normal', 'rein'}, ...
                "ItemsData", {'impure', 'normal', 'pure'}, "Value", 'normal', ...
                "ValueChangedFcn", @(~,~) obj.refresh());

            uilabel(g, "Text", "Miner");
            obj.MinerDrop = uidropdown(g, ...
                "Items", {'Mk.1', 'Mk.2', 'Mk.3'}, ...
                "ItemsData", {'miner-mk1', 'miner-mk2', 'miner-mk3'}, ...
                "ValueChangedFcn", @(~,~) obj.refresh());

            uilabel(g, "Text", "Takt [%]");
            obj.ClockField = uieditfield(g, "numeric", "Value", 100, ...
                "Limits", [1 250], "ValueChangedFcn", @(~,~) obj.refresh());

            uilabel(g, "Text", "");
            uilabel(g, "Text", "");

            uilabel(g, "Text", "Foerderrate");
            obj.RateLabel = uilabel(g, "Text", "-");

            uilabel(g, "Text", "Leistung");
            obj.PowerLabel = uilabel(g, "Text", "-");

            uilabel(g, "Text", "Band noetig");
            obj.BeltLabel = uilabel(g, "Text", "-");

            uilabel(g, "Text", "Nodes (Karte)");
            obj.NodeLabel = uilabel(g, "Text", "-");
        end

        function refresh(obj)
            minerId = string(obj.MinerDrop.Value);
            purity  = string(obj.PurityDrop.Value);
            clock   = obj.ClockField.Value;

            m   = obj.Db.miner(minerId);
            bld = obj.Db.building(minerId);

            rate  = satisfactory.model.Extraction.rate(m.baseRatePerMinute, purity, clock);
            power = satisfactory.model.Extraction.power(bld.nominalPowerMW(), clock);

            capacities = [obj.Db.Belts.itemsPerMinute];
            tiers = struct("tier", num2cell([obj.Db.Belts.tier]), ...
                           "capacity", num2cell(capacities));
            tier = satisfactory.model.Logistics.requiredTier(rate, tiers);

            res = obj.Db.resource(string(obj.ResourceDrop.Value));
            obj.NodeLabel.Text = sprintf("%d unrein / %d normal / %d rein  (%s: %d)", ...
                res.nodeCount("impure"), res.nodeCount("normal"), res.nodeCount("pure"), ...
                obj.PurityDrop.Items{strcmp(obj.PurityDrop.ItemsData, obj.PurityDrop.Value)}, ...
                res.nodeCount(purity));

            obj.RateLabel.Text  = sprintf("%.4g Items/min", rate);
            obj.PowerLabel.Text = sprintf("%.4g MW", power);
            if isnan(tier)
                n = satisfactory.model.Logistics.parallelLines(rate, max(capacities));
                obj.BeltLabel.Text = sprintf("kein Band reicht - %d x Mk.6", n);
            else
                obj.BeltLabel.Text = sprintf("Mk.%d", tier);
            end
        end
    end
end
