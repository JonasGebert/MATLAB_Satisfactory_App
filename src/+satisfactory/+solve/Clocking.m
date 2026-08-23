classdef Clocking
    % CLOCKING  Nachbearbeitung: reellwertige Maschinen-Aequivalente zu echten
    %   Gebaeuden mit Takt und Somersloops.
    %   Warum das nicht im LP steckt: docs/adr/0003-takt-ausserhalb-des-lp.md

    methods (Static)
        function plan = apply(machineEquivalents, buildings, options) %#ok<STOUT,INUSD>
            arguments
                machineEquivalents (1,:) double
                buildings (1,:) satisfactory.data.Building
                options.Strategy (1,1) string ...
                    {mustBeMember(options.Strategy, ["even" "fullPlusRemainder" "minBuildings"])} = "even"
                options.SomersloopBudget (1,1) double = 0
            end
            % TODO(M4)
            error("satisfactory:solve:notImplemented", ...
                "Clocking.apply ist noch nicht implementiert (M4).");
        end
    end
end
