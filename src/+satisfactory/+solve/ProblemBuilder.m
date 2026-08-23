classdef ProblemBuilder
    % PROBLEMBUILDER  Baut aus Datenbasis und Anfrage die LP-Matrizen.
    %   Formulierung siehe docs/ARCHITECTURE.md#der-solver.
    %
    %   Variablen (in dieser Reihenfolge im Vektor z):
    %     x_r  Maschinen-Aequivalente je Rezept, bei 100 % Takt
    %     e_i  Rohfoerderung je Item [Items/min]
    %     s_i  Senke je Item [Items/min]
    %
    %   Gleichung:  S*x + e - s = d

    properties (SetAccess = private)
        Db          satisfactory.data.Database
        RecipeIds   (1,:) string
        ItemIds     (1,:) string
    end

    methods
        function obj = ProblemBuilder(db, recipeIds)
            arguments
                db satisfactory.data.Database
                recipeIds (1,:) string
            end
            obj.Db = db;
            obj.RecipeIds = recipeIds;
            % TODO(M2): ItemIds aus den beteiligten Rezepten ableiten.
        end

        function S = stoichiometry(obj) %#ok<STOUT>
            % STOICHIOMETRY  Matrix (Items x Rezepte), Netto-Rate je Maschine.
            %   S(i,r) = (Ausgabe - Eingabe) * 60 / Dauer
            %   Baustein: satisfactory.data.Recipe.netRates()
            % TODO(M2)
            error("satisfactory:solve:notImplemented", ...
                "ProblemBuilder.stoichiometry ist noch nicht implementiert (M2).");
        end

        function p = build(obj, demand, options) %#ok<STOUT,INUSD>
            % BUILD  Liefert struct mit f, Aeq, beq, lb, ub fuer linprog.
            arguments
                obj
                demand (1,:) struct                     % Felder: item, ratePerMinute
                options.Objective (1,1) string ...
                    {mustBeMember(options.Objective, ["rawMaterial" "power" "buildings"])} = "rawMaterial"
                options.NodeLimits (1,:) struct = struct([])
                options.AllowSinks (1,:) string = string.empty
            end
            % TODO(M2)
            error("satisfactory:solve:notImplemented", ...
                "ProblemBuilder.build ist noch nicht implementiert (M2).");
        end
    end
end
