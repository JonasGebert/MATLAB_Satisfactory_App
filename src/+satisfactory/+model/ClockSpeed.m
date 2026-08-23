classdef ClockSpeed
    % CLOCKSPEED  Umrechnung von Taktrate auf Durchsatz und Leistung.
    %   Quelle: docs/GAME_MECHANICS.md#2-takt-overclock--underclock

    methods (Static)
        function f = rateFactor(clockPercent)
            % RATEFACTOR  Durchsatz skaliert linear mit dem Takt.
            arguments
                clockPercent (1,:) double {mustBePositive}
            end
            satisfactory.model.ClockSpeed.mustBeValidClock(clockPercent);
            f = clockPercent / 100;
        end

        function f = powerFactor(clockPercent)
            % POWERFACTOR  Leistung skaliert mit (Takt/100)^1.321928.
            arguments
                clockPercent (1,:) double {mustBePositive}
            end
            satisfactory.model.ClockSpeed.mustBeValidClock(clockPercent);
            f = (clockPercent / 100) .^ satisfactory.model.Constants.POWER_EXPONENT;
        end

        function p = power(basePowerMW, clockPercent, filledSlots, totalSlots)
            % POWER  Leistungsaufnahme eines Gebaeudes in MW.
            %   P = P_basis * Sloopfaktor * (Takt/100)^Exponent
            arguments
                basePowerMW  (1,1) double {mustBeNonnegative}
                clockPercent (1,1) double {mustBePositive}
                filledSlots  (1,1) double {mustBeNonnegative, mustBeInteger} = 0
                totalSlots   (1,1) double {mustBeNonnegative, mustBeInteger} = 0
            end
            sloop = satisfactory.model.Somersloop.powerFactor(filledSlots, totalSlots);
            p = basePowerMW * sloop * satisfactory.model.ClockSpeed.powerFactor(clockPercent);
        end

        function c = maxClockPercent(numShards)
            % MAXCLOCKPERCENT  Erlaubter Hoechsttakt bei n Power Shards.
            arguments
                numShards (1,1) double {mustBeNonnegative, mustBeInteger} = 0
            end
            C = satisfactory.model.Constants;
            if numShards > C.MAX_POWER_SHARDS
                error("satisfactory:clock:tooManyShards", ...
                    "Maximal %d Power Shards pro Gebaeude, %d angefragt.", ...
                    C.MAX_POWER_SHARDS, numShards);
            end
            c = 100 + numShards * C.PERCENT_PER_SHARD;
        end

        function s = distribute(machineEquivalents, strategy)
            % DISTRIBUTE  Verteilt reellwertige Maschinen-Aequivalente auf ganze Gebaeude.
            %   Nachbearbeitungsschritt nach dem LP - siehe docs/adr/0003-takt-ausserhalb-des-lp.md
            %
            %   strategy:
            %     "even"              n = ceil(x) Gebaeude, alle auf x/n Takt.
            %                         Wenigste Leistung, weil Untertakten
            %                         ueberproportional spart.
            %     "fullPlusRemainder" floor(x) Gebaeude auf 100 %, plus eines auf dem Rest.
            %                         Entspricht dem, was die meisten Spieler bauen.
            %     "minBuildings"      moeglichst wenige Gebaeude, dafuer uebertaktet
            %                         bis maximal 250 %.
            %
            %   Rueckgabe: 1xN struct mit count und clockPercent. Die Summe
            %   count*clockPercent/100 ergibt wieder machineEquivalents.
            arguments
                machineEquivalents (1,1) double {mustBePositive}
                strategy (1,1) string {mustBeMember(strategy, ...
                    ["even" "fullPlusRemainder" "minBuildings"])} = "even"
            end
            tol = 1e-9;
            x = machineEquivalents;

            switch strategy
                case "even"
                    n = ceil(x - tol);
                    s = struct("count", n, "clockPercent", 100 * x / n);

                case "fullPlusRemainder"
                    nFull = floor(x + tol);
                    rest  = x - nFull;
                    s = struct("count", {}, "clockPercent", {});
                    if nFull > 0
                        s(end+1) = struct("count", nFull, "clockPercent", 100);
                    end
                    if rest > tol
                        s(end+1) = struct("count", 1, "clockPercent", 100 * rest);
                    end
                    s = reshape(s, 1, []);

                case "minBuildings"
                    maxFactor = satisfactory.model.Constants.MAX_CLOCK_PERCENT / 100;
                    n = ceil(x / maxFactor - tol);
                    s = struct("count", n, "clockPercent", 100 * x / n);
            end
        end

    end

    methods (Static, Access = private)
        function mustBeValidClock(clockPercent)
            C = satisfactory.model.Constants;
            if any(clockPercent < C.MIN_CLOCK_PERCENT) || any(clockPercent > C.MAX_CLOCK_PERCENT)
                error("satisfactory:clock:outOfRange", ...
                    "Takt muss zwischen %d %% und %d %% liegen.", ...
                    C.MIN_CLOCK_PERCENT, C.MAX_CLOCK_PERCENT);
            end
        end
    end
end
