classdef ResultPanel < handle
    % RESULTPANEL  Zeigt ein satisfactory.solve.SolveResult an.
    %   Rechnet nichts nach ausser der Leistung je Tabellenzeile - alle
    %   Kennzahlen kommen aus dem Ergebnisobjekt.

    properties (SetAccess = private)
        Panel      matlab.ui.container.Panel
        Summary    matlab.ui.control.Label
        RawLabel   matlab.ui.control.Label
        Table      matlab.ui.control.Table
        Messages   matlab.ui.control.TextArea
    end

    methods
        function obj = ResultPanel(parent)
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

        function show(obj, result, db)
            % SHOW  Uebernimmt eine Loesung in Tabelle, Kennzahlen und Meldungen.
            arguments
                obj
                result (1,1) satisfactory.solve.SolveResult
                db satisfactory.data.Database
            end
            n = numel(result.Buildings);
            gebaeude = strings(n, 1);
            rezept   = strings(n, 1);
            anzahl   = zeros(n, 1);
            takt     = zeros(n, 1);
            sloops   = zeros(n, 1);
            leistung = zeros(n, 1);

            for k = 1:n
                entry = result.Buildings(k);
                b = db.building(entry.buildingId);
                r = db.recipe(entry.recipeId);
                gebaeude(k) = b.NameDe;
                rezept(k)   = r.NameDe;
                anzahl(k)   = entry.count;
                takt(k)     = entry.clockPercent;
                sloops(k)   = entry.sloops;
                amp = satisfactory.model.Somersloop.outputFactor(entry.sloops, b.SomersloopSlots);
                leistung(k) = entry.count * amp^2 * satisfactory.model.ClockSpeed.power( ...
                    b.nominalPowerMW(), max(entry.clockPercent, ...
                    satisfactory.model.Constants.MIN_CLOCK_PERCENT));
            end

            obj.Table.Data = table(gebaeude, rezept, anzahl, takt, sloops, leistung);
            obj.Table.ColumnName = {'Gebaeude', 'Rezept', 'Anzahl', 'Takt %', 'Sloops', 'MW'};

            summary = sprintf("%d Gebaeude  |  %.4g MW gesamt", ...
                sum(anzahl), result.TotalPowerMW);
            if result.SomersloopsUsed > 0
                summary = summary + sprintf("  |  %g Somersloops verbaut (Budget %g)", ...
                    result.SomersloopsUsed, result.SomersloopBudget);
            end
            obj.Summary.Text = summary;
            obj.RawLabel.Text = "Rohstoffe:  " + obj.rawText(result, db);
            obj.Messages.Value = obj.messageText(result);
        end

        function showError(obj, err)
            % SHOWERROR  Eine gescheiterte Anfrage gehoert ins Fenster, nicht
            %   in die Konsole.
            obj.Table.Data = table();
            obj.Summary.Text = "Keine Loesung";
            obj.RawLabel.Text = "Rohstoffe:  -";
            obj.Messages.Value = cellstr(string(err.message));
        end
    end

    methods (Access = private)
        function build(obj, parent)
            obj.Panel = uipanel(parent, "Title", "Produktionskette");
            g = uigridlayout(obj.Panel, [4 1]);
            g.RowHeight = {22, 22, '1x', 80};

            obj.Summary = uilabel(g, "Text", "noch nichts berechnet", ...
                "FontWeight", "bold");
            obj.Summary.Layout.Row = 1;

            obj.RawLabel = uilabel(g, "Text", "Rohstoffe:  -");
            obj.RawLabel.Layout.Row = 2;

            obj.Table = uitable(g);
            obj.Table.Layout.Row = 3;

            obj.Messages = uitextarea(g, "Editable", "off", ...
                "Value", {'Zielitem und Rate waehlen, dann Berechnen.'});
            obj.Messages.Layout.Row = 4;
        end

        function s = rawText(~, result, db)
            if isempty(result.RawInputs)
                s = "-";
                return
            end
            parts = strings(1, numel(result.RawInputs));
            for k = 1:numel(result.RawInputs)
                it = db.item(result.RawInputs(k).item);
                parts(k) = sprintf("%s %.4g %s", it.NameDe, ...
                    result.RawInputs(k).ratePerMinute, it.unit());
            end
            s = strjoin(parts, "   ");
        end

        function c = messageText(~, result)
            if isempty(result.Warnings)
                c = {'Keine Warnungen. Alle Nebenprodukte sind verbraucht.'};
            else
                c = cellstr(result.Warnings(:));
            end
        end
    end
end
