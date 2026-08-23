classdef Constants
    % CONSTANTS  Feste Spielkonstanten.
    %   Jede Zahl hier ist in docs/GAME_MECHANICS.md belegt. Neue Konstanten nur
    %   mit Quellenangabe im Kommentar aufnehmen. Rezept- und Gebaeudewerte
    %   gehoeren NICHT hierher, sondern nach data/*.json.

    properties (Constant)
        % Leistungsexponent fuer Produktionsgebaeude und Extraktoren.
        % Entspricht log2(2.5). Generatoren skalieren linear (Exponent 1).
        % Quelle: docs/GAME_MECHANICS.md#2-takt-overclock--underclock
        POWER_EXPONENT = 1.321928

        MIN_CLOCK_PERCENT = 1
        MAX_CLOCK_PERCENT = 250

        MAX_POWER_SHARDS  = 3
        PERCENT_PER_SHARD = 50

        SECONDS_PER_MINUTE = 60

        % Quelle: docs/GAME_MECHANICS.md#11-grundformel
        PURITY_FACTORS = struct("impure", 0.5, "normal", 1.0, "pure", 2.0)

        % Quelle: docs/GAME_MECHANICS.md#3-somersloop--produktionsverstaerkung
        TOTAL_SOMERSLOOPS = 106
    end

    methods (Static)
        function f = purityFactor(purity)
            % PURITYFACTOR  Faktor 0.5 / 1.0 / 2.0 fuer eine Reinheitsstufe.
            arguments
                purity (1,1) string {mustBeMember(purity, ["impure" "normal" "pure"])}
            end
            f = satisfactory.model.Constants.PURITY_FACTORS.(purity);
        end
    end
end
