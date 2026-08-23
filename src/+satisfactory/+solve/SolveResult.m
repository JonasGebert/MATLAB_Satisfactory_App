classdef SolveResult
    % SOLVERESULT  Ergebnis einer Kettenberechnung. Reines Datenobjekt.

    properties
        Buildings   (1,:) struct   % buildingId, recipeId, count, clockPercent, sloops
        RawInputs   (1,:) struct   % item, ratePerMinute
        Byproducts  (1,:) struct   % item, ratePerMinute, sinkRequired
        TotalPowerMW (1,1) double = 0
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
            t = struct2table(obj.Buildings, "AsArray", true);
        end
    end
end
