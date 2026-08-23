classdef MainWindow < handle
    % MAINWINDOW  Hauptfenster der App.
    %   Programmatisch gebaut - kein App Designer, siehe docs/adr/0001-programmatische-ui.md
    %
    %   Stand: das Foerder-Panel ist funktionsfaehig (nutzt satisfactory.model.Extraction).
    %   Die Ketten-Panels warten auf den Solver (Meilenstein M2/M3).

    properties (SetAccess = private)
        Figure      matlab.ui.Figure
        Db          satisfactory.data.Database
        SourcePanel satisfactory.ui.panel.SourcePanel
    end

    methods
        function obj = MainWindow(dataDir)
            arguments
                dataDir (1,1) string = satisfactory.data.Database.defaultDataDir()
            end
            obj.Db = satisfactory.data.Database.instance(dataDir);
            obj.buildUi();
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
                "Position", [100 100 1000 640]);

            root = uigridlayout(obj.Figure, [2 2]);
            % char statt string: RowHeight/ColumnWidth erwarten '1x' als Zeichenvektor.
            root.RowHeight   = {'1x', 28};
            root.ColumnWidth = {360, '1x'};

            obj.SourcePanel = satisfactory.ui.panel.SourcePanel(root, obj.Db);
            obj.SourcePanel.place(1, 1);

            placeholder = uipanel(root, "Title", "Produktionskette");
            placeholder.Layout.Row = 1;
            placeholder.Layout.Column = 2;
            pg = uigridlayout(placeholder, [1 1]);
            uilabel(pg, ...
                "Text", "Der Ketten-Solver kommt in Meilenstein M2/M3." + newline + ...
                        "Siehe docs/ROADMAP.md.", ...
                "HorizontalAlignment", "center");

            status = uilabel(root, "Text", obj.statusText());
            status.Layout.Row = 2;
            status.Layout.Column = [1 2];
        end

        function s = statusText(obj)
            unverified = sum(~[obj.Db.Recipes.Verified]);
            s = sprintf("  %d Rezepte geladen, davon %d noch ungeprueft  |  linprog verfuegbar: %s", ...
                numel(obj.Db.Recipes), unverified, ...
                string(satisfactory.solve.LpSolver.isAvailable()));
        end
    end
end
