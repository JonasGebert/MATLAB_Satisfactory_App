classdef tClockSpeed < matlab.unittest.TestCase
    % Sollwerte aus docs/GAME_MECHANICS.md, Abschnitte 2 und 4.
    % Die exakten Faelle nutzen aus, dass der Exponent log2(2.5) ist:
    %   2^log2(2.5)   = 2.5     (200 % Takt -> exakt 2.5-facher Verbrauch)
    %   0.5^log2(2.5) = 0.4     (50 %  Takt -> exakt 0.4-facher Verbrauch)
    %   0.25^log2(2.5)= 0.16

    methods (Test)
        function exponentIsLog2OfTwoAndAHalf(tc)
            tc.verifyEqual(satisfactory.model.Constants.POWER_EXPONENT, log2(2.5), ...
                "AbsTol", 1e-6, ...
                "Der dokumentierte Exponent 1.321928 muss log2(2.5) sein.");
        end

        function rateScalesLinearly(tc)
            tc.verifyEqual(satisfactory.model.ClockSpeed.rateFactor(250), 2.5, "AbsTol", 1e-12);
            tc.verifyEqual(satisfactory.model.ClockSpeed.rateFactor(50),  0.5, "AbsTol", 1e-12);
        end

        function powerFactorExactCases(tc)
            f = @satisfactory.model.ClockSpeed.powerFactor;
            tc.verifyEqual(f(100),  1.00, "AbsTol", 1e-9);
            tc.verifyEqual(f(200),  2.50, "AbsTol", 1e-5);
            tc.verifyEqual(f(50),   0.40, "AbsTol", 1e-5);
            tc.verifyEqual(f(25),   0.16, "AbsTol", 1e-5);
        end

        function foundryPowerMatchesWikiTable(tc)
            % Giesserei: 16 MW Basis -> 27.35 / 40 / 53.72 MW
            p = @(c) satisfactory.model.ClockSpeed.power(16, c);
            tc.verifyEqual(p(150), 27.35, "AbsTol", 0.01);
            tc.verifyEqual(p(200), 40.00, "AbsTol", 0.01);
            tc.verifyEqual(p(250), 53.72, "AbsTol", 0.01);
        end

        function refineryPowerMatchesWikiTable(tc)
            tc.verifyEqual(satisfactory.model.ClockSpeed.power(30, 250), 100.73, "AbsTol", 0.01);
        end

        function smelterAtQuarterClock(tc)
            tc.verifyEqual(satisfactory.model.ClockSpeed.power(4, 25), 0.64, "AbsTol", 0.01);
        end

        function maxClockFollowsShardCount(tc)
            m = @satisfactory.model.ClockSpeed.maxClockPercent;
            tc.verifyEqual(m(0), 100);
            tc.verifyEqual(m(1), 150);
            tc.verifyEqual(m(3), 250);
            tc.verifyError(@() m(4), "satisfactory:clock:tooManyShards");
        end

        function clockOutOfRangeRejected(tc)
            tc.verifyError(@() satisfactory.model.ClockSpeed.rateFactor(260), ...
                "satisfactory:clock:outOfRange");
        end
    end
end
