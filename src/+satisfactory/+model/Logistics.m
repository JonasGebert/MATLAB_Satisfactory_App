classdef Logistics
    % LOGISTICS  Band- und Rohrstufen als Durchsatzgrenze.
    %   Daten aus data/logistics.json - diese Klasse rechnet nur damit.

    methods (Static)
        function tier = requiredTier(rate, tiers)
            % REQUIREDTIER  Niedrigste Stufe, die rate traegt. NaN wenn keine reicht.
            arguments
                rate  (1,1) double {mustBeNonnegative}
                tiers (1,:) struct   % Felder: tier, capacity
            end
            capacities = [tiers.capacity];
            idx = find(capacities >= rate, 1, "first");
            if isempty(idx)
                tier = NaN;
            else
                tier = tiers(idx).tier;
            end
        end

        function n = parallelLines(rate, capacity)
            % PARALLELLINES  Anzahl Baender/Rohre der gegebenen Kapazitaet fuer rate.
            arguments
                rate     (1,1) double {mustBeNonnegative}
                capacity (1,1) double {mustBePositive}
            end
            n = ceil(rate / capacity);
        end
    end
end
