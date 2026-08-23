classdef MainWindow < handle
    % MAINWINDOW  Hauptfenster der App.
    %   Programmatisch gebaut - kein App Designer, siehe docs/adr/0001-programmatische-ui.md
    %
    %   Links der Vorwaertsmodus (welche Nodes habe ich, was traegt das) und
    %   darunter der Rueckwaertsmodus (welche Zielrate will ich). Die beiden
    %   sind ueber die Node-Grenzen verbunden: was im Vorwaertsmodus als Grenze
    %   uebernommen wird, begrenzt die Rohfoerderung im Ketten-Solver.

    properties (SetAccess = private)
        Figure      matlab.ui.Figure
        Db          satisfactory.data.Database
        SourcePanel satisfactory.ui.panel.SourcePanel
        TargetPanel satisfactory.ui.panel.TargetPanel
        ResultPanel satisfactory.ui.panel.ResultPanel
        LastResult  satisfactory.solve.SolveResult
        NodeLimits  (1,:) struct = struct("item", cell(1,0), "ratePerMinute", cell(1,0))
    end

    methods
        function obj = MainWindow(dataDir)
            arguments
                dataDir (1,1) string = satisfactory.data.Database.defaultDataDir()
            end
            obj.Db = satisfactory.data.Database.instance(dataDir);
            obj.buildUi();
        end

        function setNodeLimit(obj, itemId, ratePerMinute)
            % SETNODELIMIT  Uebernimmt eine Ausstattung als Obergrenze.
            %   Ein zweiter Aufruf fuer dieselbe Ressource ersetzt den Wert,
            %   er addiert sich nicht - sonst waere zweimal Klicken ein Fehler.
            arguments
                obj
                itemId (1,1) string
                ratePerMinute (1,1) double {mustBeNonnegative}
            end
            keep = true(1, numel(obj.NodeLimits));
            for k = 1:numel(obj.NodeLimits)
                keep(k) = string(obj.NodeLimits(k).item) ~= itemId;
            end
            obj.NodeLimits = obj.NodeLimits(keep);
            obj.NodeLimits(end+1) = struct("item", itemId, "ratePerMinute", ratePerMinute);
            obj.showLimits();
        end

        function clearNodeLimits(obj)
            obj.NodeLimits = struct("item", cell(1,0), "ratePerMinute", cell(1,0));
            obj.showLimits();
        end

        function compute(obj, request)
            % COMPUTE  Fuehrt eine Anfrage aus. Oeffentlich, damit Tests sie
            %   ohne Klick ausloesen koennen.
            arguments
                obj
                request (1,1) struct
            end
            try
                r = satisfactory.solve.Planner.plan(obj.Db, request.demand, ...
                    "Alternates",       request.alternates, ...
                    "Objective",        request.objective, ...
                    "Weighting",        request.weighting, ...
                    "SomersloopBudget", request.somersloopBudget, ...
                    "NodeLimits",       obj.NodeLimits);
                r = satisfactory.solve.Clocking.apply(obj.Db, r, ...
                    "Strategy", request.strategy);
                obj.LastResult = r;
                obj.ResultPanel.show(r, obj.Db);
            catch err
                obj.ResultPanel.showError(err);
            end
        end

        function delete(obj)
            if ~isempty(obj.Figure) && isvalid(obj.Figure)
                delete(obj.Figure);
            end
        end
    end

    methods (Access = private)
        function buildUi(obj)
            obj.Figure = uifigure( ...
                "Name", "Satisfactory Produktionsplaner", ...
                "Position", [80 60 1220 840]);

            root = uigridlayout(obj.Figure, [2 2]);
            root.RowHeight   = {'1x', 24};
            root.ColumnWidth = {420, '1x'};

            left = uigridlayout(root, [2 1]);
            left.RowHeight = {370, '1x'};
            left.Padding   = [0 0 0 0];
            left.Layout.Row = 1;
            left.Layout.Column = 1;

            obj.SourcePanel = satisfactory.ui.panel.SourcePanel(left, obj.Db, ...
                @(item, rate) obj.setNodeLimit(item, rate), ...
                @() obj.clearNodeLimits());
            obj.SourcePanel.place(1, 1);

            obj.TargetPanel = satisfactory.ui.panel.TargetPanel(left, obj.Db, ...
                @(req) obj.compute(req));
            obj.TargetPanel.place(2, 1);

            obj.ResultPanel = satisfactory.ui.panel.ResultPanel(root);
            obj.ResultPanel.place(1, 2);

            status = uilabel(root, "Text", obj.statusText());
            status.Layout.Row = 2;
            status.Layout.Column = [1 2];
        end

        function showLimits(obj)
            if isempty(obj.NodeLimits)
                obj.SourcePanel.showLimits("Keine Grenzen gesetzt.");
                return
            end
            parts = strings(1, numel(obj.NodeLimits));
            for k = 1:numel(obj.NodeLimits)
                it = obj.Db.item(string(obj.NodeLimits(k).item));
                parts(k) = sprintf("%s %.6g", it.NameDe, obj.NodeLimits(k).ratePerMinute);
            end
            obj.SourcePanel.showLimits("Grenzen: " + strjoin(parts, ",  "));
        end

        function s = statusText(obj)
            if satisfactory.solve.LpSolver.isAvailable()
                solver = "linprog bereit";
            else
                solver = "linprog fehlt - Ketten-Solver deaktiviert";
            end
            s = sprintf("  %d Rezepte, %d Items, Spielversion 1.1  |  %s", ...
                numel(obj.Db.Recipes), numel(obj.Db.Items), solver);
        end
    end
end
