classdef tLogistics < matlab.unittest.TestCase
    % Sollwerte aus docs/GAME_MECHANICS.md, Abschnitt 6.

    properties (Constant)
        BELTS = struct( ...
            "tier",     {1, 2, 3, 4, 5, 6}, ...
            "capacity", {60, 120, 270, 480, 780, 1200});
    end

    methods (Test)
        function picksLowestSufficientTier(tc)
            t = @(r) satisfactory.model.Logistics.requiredTier(r, tLogistics.BELTS);
            tc.verifyEqual(t(60),   1);
            tc.verifyEqual(t(61),   2);
            tc.verifyEqual(t(270),  3);
            tc.verifyEqual(t(480),  4);   % Mk.3-Miner auf reinem Node passt exakt auf Mk.4
            tc.verifyEqual(t(1200), 6);
        end

        function nothingCarriesOverMaximum(tc)
            tc.verifyTrue(isnan(satisfactory.model.Logistics.requiredTier(1201, tLogistics.BELTS)));
        end

        function parallelLinesRoundUp(tc)
            tc.verifyEqual(satisfactory.model.Logistics.parallelLines(1201, 1200), 2);
            tc.verifyEqual(satisfactory.model.Logistics.parallelLines(1200, 1200), 1);
        end
    end
end
