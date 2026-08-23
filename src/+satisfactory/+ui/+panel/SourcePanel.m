classdef SourcePanel < handle
    % SOURCEPANEL  Vorwaertsmodus: Ressource, Reinheit, Miner, Takt -> Rate, Strom, Band.
    %   Rechnet ausschliesslich ueber satisfactory.model.* - keine Spielzahl in dieser Datei.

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
    end

    properties (Dependent)
        Layout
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

        function l = get.Layout(obj)
            l = obj.Panel.Layout;
        end
    end

    methods (Access = private)
        function build(obj, parent)
            obj.Panel = uipanel(parent, "Title", "Foerderung");
            g = uigridlayout(obj.Panel, [8 2]);
            g.RowHeight   = repmat({26}, 1, 8);
            g.ColumnWidth = {110, "1x"};

            mineable = obj.Db.Resources(arrayfun(@(r) r.Extractor == "miner", obj.Db.Resources));
            names = strings(1, numel(mineable));
            for k = 1:numel(mineable)
                it = obj.Db.item(mineable(k).Id);
                names(k) = it.NameDe;
            end

            uilabel(g, "Text", "Ressource");
            obj.ResourceDrop = uidropdown(g, "Items", names, ...
                "ItemsData", [mineable.Id], "ValueChangedFcn", @(~,~) obj.refresh());

            uilabel(g, "Text", "Reinheit");
            obj.PurityDrop = uidropdown(g, ...
                "Items", ["unrein" "normal" "rein"], ...
                "ItemsData", ["impure" "normal" "pure"], "Value", "normal", ...
                "ValueChangedFcn", @(~,~) obj.refresh());

            uilabel(g, "Text", "Miner");
            obj.MinerDrop = uidropdown(g, ...
                "Items", ["Mk.1" "Mk.2" "Mk.3"], ...
                "ItemsData", ["miner-mk1" "miner-mk2" "miner-mk3"], ...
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
        end

        function refresh(obj)
            minerId = string(obj.MinerDrop.Value);
            purity  = string(obj.PurityDrop.Value);
            clock   = obj.ClockField.Value;

            base = obj.baseRateFor(minerId);
            bld  = obj.Db.building(minerId);

            rate  = satisfactory.model.Extraction.rate(base, purity, clock);
            power = satisfactory.model.Extraction.power(bld.nominalPowerMW(), clock);

            tiers = struct( ...
                "tier",     num2cell([obj.Db.Belts.tier]), ...
                "capacity", num2cell([obj.Db.Belts.itemsPerMinute]));
            tier = satisfactory.model.Logistics.requiredTier(rate, tiers);

            obj.RateLabel.Text  = sprintf("%.4g Items/min", rate);
            obj.PowerLabel.Text = sprintf("%.4g MW", power);
            if isnan(tier)
                obj.BeltLabel.Text = sprintf("kein Band reicht - %d parallele Mk.6", ...
                    satisfactory.model.Logistics.parallelLines(rate, max([obj.Db.Belts.itemsPerMinute])));
            else
                obj.BeltLabel.Text = sprintf("Mk.%d", tier);
            end
        end

        function base = baseRateFor(obj, minerId)
            % Grundrate aus resources.json, nicht aus dem Code.
            j = satisfactory.util.readJson(fullfile(obj.Db.DataDir, "resources.json"));
            miners = satisfactory.util.toStructArray(j.miners);
            idx = find(strcmp({miners.building}, minerId), 1);
            if isempty(idx)
                error("satisfactory:ui:unknownMiner", "Unbekannter Miner: %s", minerId);
            end
            base = miners(idx).baseRatePerMinute;
        end
    end
end
