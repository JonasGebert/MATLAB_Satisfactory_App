classdef Extraction
    % EXTRACTION  Foerderraten von Minern und Fluid-Extraktoren.
    %   Rate = Reinheitsfaktor * Grundrate * (Takt/100)
    %   Quelle: docs/GAME_MECHANICS.md#1-foerderung-miner

    methods (Static)
        function r = rate(baseRatePerMinute, purity, clockPercent)
            % RATE  Foerderrate in Items/min bzw. m^3/min.
            arguments
                baseRatePerMinute (1,1) double {mustBePositive}
                purity (1,1) string {mustBeMember(purity, ["impure" "normal" "pure"])}
                clockPercent (1,1) double {mustBePositive} = 100
            end
            r = satisfactory.model.Constants.purityFactor(purity) ...
                * baseRatePerMinute ...
                * satisfactory.model.ClockSpeed.rateFactor(clockPercent);
        end

        function p = power(basePowerMW, clockPercent)
            % POWER  Leistungsaufnahme eines Extraktors in MW.
            %   Extraktoren haben keine Somersloop-Slots.
            arguments
                basePowerMW  (1,1) double {mustBePositive}
                clockPercent (1,1) double {mustBePositive} = 100
            end
            p = satisfactory.model.ClockSpeed.power(basePowerMW, clockPercent, 0, 0);
        end

        function [effective, bottleneck] = throughput(extractionRate, beltCapacity)
            % THROUGHPUT  Real abfliessende Rate unter Beruecksichtigung des Bandes.
            %   Ein Miner hat genau einen Ausgang - alles darueber verpufft.
            %   Quelle: docs/GAME_MECHANICS.md#13-wichtiger-engpass
            arguments
                extractionRate (1,1) double {mustBeNonnegative}
                beltCapacity   (1,1) double {mustBePositive}
            end
            effective  = min(extractionRate, beltCapacity);
            bottleneck = extractionRate > beltCapacity;
        end
    end
end
