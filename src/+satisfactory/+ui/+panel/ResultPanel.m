classdef ResultPanel < handle
    % RESULTPANEL  Zeigt ein satisfactory.solve.SolveResult an und exportiert es.
    %   Rechnet nichts nach ausser der Leistung je Tabellenzeile - alle
    %   Kennzahlen kommen aus dem Ergebnisobjekt.

    properties (SetAccess = private)
        Panel        matlab.ui.container.Panel
        Summary      matlab.ui.control.Label
        RawLabel     matlab.ui.control.Label
        Table        matlab.ui.control.Table
        Messages     matlab.ui.control.TextArea
        ExportButton matlab.ui.control.Button
        LastResult   satisfactory.solve.SolveResult
        Db           satisfactory.data.Database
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
            obj.LastResult = result;
            obj.Db = db;

            t = obj.buildingTable();
            obj.Table.Data = t;
            obj.Table.ColumnName = {'Gebaeude', 'Rezept', 'Anzahl', 'Takt %', 'Sloops', 'MW'};

            summary = sprintf("%d Gebaeude  |  %.4g MW gesamt", ...
                sum(t.Anzahl), result.TotalPowerMW);
            if result.SomersloopsUsed > 0
                summary = summary + sprintf("  |  %g Somersloops verbaut (Budget %g)", ...
                    result.SomersloopsUsed, result.SomersloopBudget);
            end
            obj.Summary.Text = summary;
            obj.RawLabel.Text = "Rohstoffe:  " + obj.rawText();
            obj.Messages.Value = obj.messageText();
            obj.ExportButton.Enable = "on";
        end

        function showError(obj, err)
            % SHOWERROR  Eine gescheiterte Anfrage gehoert ins Fenster, nicht
            %   in die Konsole.
            obj.LastResult = satisfactory.solve.SolveResult.empty;
            obj.Table.Data = table();
            obj.Summary.Text = "Keine Loesung";
            obj.RawLabel.Text = "Rohstoffe:  -";
            obj.Messages.Value = cellstr(string(err.message));
            obj.ExportButton.Enable = "off";
        end

        function exportTo(obj, path)
            % EXPORTTO  Schreibt das Ergebnis als Excel-Mappe mit vier Blaettern.
            %   Oeffentlich und ohne Dialog, damit Tests den Export pruefen koennen.
            arguments
                obj
                path (1,1) string
            end
            if isempty(obj.LastResult)
                error("satisfactory:ui:nothingToExport", ...
                    "Es gibt noch kein Ergebnis zum Exportieren.");
            end
            if isfile(path)
                delete(path);
            end
            writetable(obj.buildingTable(),  path, "Sheet", "Gebaeude");
            writetable(obj.rawTable(),       path, "Sheet", "Rohstoffe");
            writetable(obj.byproductTable(), path, "Sheet", "Nebenprodukte");
            writetable(obj.noteTable(),      path, "Sheet", "Hinweise");
        end

        function t = buildingTable(obj)
            % BUILDINGTABLE  Die Gebaeudeliste als table.
            r = obj.LastResult;
            if isempty(r) || isempty(r.Buildings)
                t = table('Size', [0 6], ...
                    'VariableTypes', {'string','string','double','double','double','double'}, ...
                    'VariableNames', {'Gebaeude','Rezept','Anzahl','Takt','Sloops','MW'});
                return
            end
            n = numel(r.Buildings);
            Gebaeude = strings(n, 1); Rezept = strings(n, 1);
            Anzahl = zeros(n, 1); Takt = zeros(n, 1);
            Sloops = zeros(n, 1); MW = zeros(n, 1);
            for k = 1:n
                e = r.Buildings(k);
                b = obj.Db.building(e.buildingId);
                rec = obj.Db.recipe(e.recipeId);
                amp = satisfactory.model.Somersloop.outputFactor(e.sloops, b.SomersloopSlots);
                Gebaeude(k) = b.NameDe;
                Rezept(k)   = rec.NameDe;
                Anzahl(k)   = e.count;
                Takt(k)     = e.clockPercent;
                Sloops(k)   = e.sloops;
                MW(k) = e.count * amp^2 * satisfactory.model.ClockSpeed.power( ...
                    b.nominalPowerMW(), max(e.clockPercent, ...
                    satisfactory.model.Constants.MIN_CLOCK_PERCENT));
            end
            t = table(Gebaeude, Rezept, Anzahl, Takt, Sloops, MW);
        end
    end

    methods (Access = private)
        function build(obj, parent)
            obj.Panel = uipanel(parent, "Title", "Produktionskette");
            g = uigridlayout(obj.Panel, [5 1]);
            g.RowHeight = {22, 22, '1x', 80, 30};

            obj.Summary = uilabel(g, "Text", "noch nichts berechnet", "FontWeight", "bold");
            obj.Summary.Layout.Row = 1;

            obj.RawLabel = uilabel(g, "Text", "Rohstoffe:  -");
            obj.RawLabel.Layout.Row = 2;

            obj.Table = uitable(g);
            obj.Table.Layout.Row = 3;

            obj.Messages = uitextarea(g, "Editable", "off", ...
                "Value", {'Zielitem und Rate waehlen, dann Berechnen.'});
            obj.Messages.Layout.Row = 4;

            obj.ExportButton = uibutton(g, "Text", "Als Excel speichern", ...
                "Enable", "off", "ButtonPushedFcn", @(~,~) obj.askAndExport());
            obj.ExportButton.Layout.Row = 5;
        end

        function askAndExport(obj)
            [file, folder] = uiputfile("*.xlsx", "Produktionskette speichern", ...
                "satisfactory-plan.xlsx");
            if isequal(file, 0)
                return
            end
            target = string(fullfile(folder, file));
            try
                obj.exportTo(target);
                obj.Messages.Value = cellstr("Gespeichert: " + target);
            catch err
                obj.Messages.Value = cellstr("Export fehlgeschlagen: " + string(err.message));
            end
        end

        function t = rawTable(obj)
            r = obj.LastResult;
            n = numel(r.RawInputs);
            if n == 0
                t = table("keine", 0, "-", 'VariableNames', {'Rohstoff','ProMinute','Einheit'});
                return
            end
            Rohstoff = strings(n, 1); ProMinute = zeros(n, 1); Einheit = strings(n, 1);
            for k = 1:n
                it = obj.Db.item(r.RawInputs(k).item);
                Rohstoff(k)  = it.NameDe;
                ProMinute(k) = r.RawInputs(k).ratePerMinute;
                Einheit(k)   = it.unit();
            end
            t = table(Rohstoff, ProMinute, Einheit);
        end

        function t = byproductTable(obj)
            r = obj.LastResult;
            n = numel(r.Byproducts);
            if n == 0
                t = table("keine", 0, "-", 'VariableNames', {'Nebenprodukt','ProMinute','Einheit'});
                return
            end
            Nebenprodukt = strings(n, 1); ProMinute = zeros(n, 1); Einheit = strings(n, 1);
            for k = 1:n
                it = obj.Db.item(r.Byproducts(k).item);
                Nebenprodukt(k) = it.NameDe;
                ProMinute(k)    = r.Byproducts(k).ratePerMinute;
                Einheit(k)      = it.unit();
            end
            t = table(Nebenprodukt, ProMinute, Einheit);
        end

        function t = noteTable(obj)
            r = obj.LastResult;
            bt = obj.buildingTable();
            Kennzahl = ["Gebaeude gesamt"; "Leistung [MW]"; "Somersloops verbaut"; ...
                        "Somersloop-Budget"; "Zielfunktion"];
            Wert = [string(sum(bt.Anzahl)); string(r.TotalPowerMW); ...
                    string(r.SomersloopsUsed); string(r.SomersloopBudget); r.Objective];
            if ~isempty(r.Warnings)
                Kennzahl = [Kennzahl; repmat("Hinweis", numel(r.Warnings), 1)];
                Wert     = [Wert; r.Warnings(:)];
            end
            t = table(Kennzahl, Wert);
        end

        function s = rawText(obj)
            r = obj.LastResult;
            if isempty(r.RawInputs)
                s = "-";
                return
            end
            parts = strings(1, numel(r.RawInputs));
            for k = 1:numel(r.RawInputs)
                it = obj.Db.item(r.RawInputs(k).item);
                parts(k) = sprintf("%s %.4g %s", it.NameDe, ...
                    r.RawInputs(k).ratePerMinute, it.unit());
            end
            s = strjoin(parts, "   ");
        end

        function c = messageText(obj)
            if isempty(obj.LastResult.Warnings)
                c = {'Keine Warnungen. Alle Nebenprodukte sind verbraucht.'};
            else
                c = cellstr(obj.LastResult.Warnings(:));
            end
        end
    end
end
