classdef SolveResult
    % SOLVERESULT  Ergebnis einer Kettenberechnung. Reines Datenobjekt.

    properties
        Buildings   (1,:) struct   % buildingId, recipeId, count, clockPercent, sloops
        RawInputs   (1,:) struct   % item, ratePerMinute
        Byproducts  (1,:) struct   % item, ratePerMinute, sinkRequired
        TotalPowerMW (1,1) double = 0
        SomersloopBudget (1,1) double = 0
        SomersloopsUsed  (1,1) double = 0
        Warnings    (1,:) string = string.empty
        Objective   (1,1) string = "rawMaterial"
    end

    methods
        function obj = addWarning(obj, msg)
            arguments
                obj
                msg (1,1) string
            end
            obj.Warnings(end+1) = msg;
        end

        function t = buildingTable(obj)
            % BUILDINGTABLE  Ergebnis als table fuer die UI.
            if isempty(obj.Buildings)
                t = table('Size', [0 5], ...
                    'VariableTypes', {'string','string','double','double','double'}, ...
                    'VariableNames', {'buildingId','recipeId','count','clockPercent','sloops'});
                return
            end
            t = struct2table(obj.Buildings, "AsArray", true);
        end

        function n = totalMachines(obj)
            % TOTALMACHINES  Summe der Maschinen-Aequivalente, nicht ganzer Gebaeude.
            if isempty(obj.Buildings)
                n = 0;
            else
                n = sum([obj.Buildings.count]);
            end
        end

        function r = rawRate(obj, itemId)
            % RAWRATE  Rohstoffbedarf eines Items, 0 wenn es nicht vorkommt.
            arguments
                obj
                itemId (1,1) string
            end
            r = 0;
            if isempty(obj.RawInputs)
                return
            end
            hit = obj.RawInputs([obj.RawInputs.item] == itemId);
            if ~isempty(hit)
                r = sum([hit.ratePerMinute]);
            end
        end

        function ids = recipeIds(obj)
            % RECIPEIDS  Welche Rezepte die Loesung benutzt.
            if isempty(obj.Buildings)
                ids = string.empty(1, 0);
            else
                ids = [obj.Buildings.recipeId];
            end
        end
    end
end
