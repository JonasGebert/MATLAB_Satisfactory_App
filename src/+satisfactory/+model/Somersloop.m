classdef Somersloop
    % SOMERSLOOP  Produktionsverstaerkung.
    %   Ausgabe  = Basis * (1 + belegt/gesamt)
    %   Leistung = Basis * (1 + belegt/gesamt)^2
    %   Quelle: docs/GAME_MECHANICS.md#3-somersloop--produktionsverstaerkung

    methods (Static)
        function f = outputFactor(filledSlots, totalSlots)
            arguments
                filledSlots (1,1) double {mustBeNonnegative, mustBeInteger}
                totalSlots  (1,1) double {mustBeNonnegative, mustBeInteger}
            end
            satisfactory.model.Somersloop.mustBeValidSlots(filledSlots, totalSlots);
            if totalSlots == 0
                f = 1;
            else
                f = 1 + filledSlots / totalSlots;
            end
        end

        function f = powerFactor(filledSlots, totalSlots)
            arguments
                filledSlots (1,1) double {mustBeNonnegative, mustBeInteger}
                totalSlots  (1,1) double {mustBeNonnegative, mustBeInteger}
            end
            f = satisfactory.model.Somersloop.outputFactor(filledSlots, totalSlots) ^ 2;
        end
    end

    methods (Static, Access = private)
        function mustBeValidSlots(filledSlots, totalSlots)
            if filledSlots > totalSlots
                error("satisfactory:somersloop:tooManySloops", ...
                    "%d Somersloops in ein Gebaeude mit %d Slots.", filledSlots, totalSlots);
            end
        end
    end
end
