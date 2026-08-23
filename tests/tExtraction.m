classdef tExtraction < matlab.unittest.TestCase
    % Sollwerte aus docs/GAME_MECHANICS.md, Abschnitt 1 und 5.

    properties (Constant)
        BASE = struct("mk1", 60, "mk2", 120, "mk3", 240);
    end

    methods (Test)
        function minerRateTableMatchesWiki(tc)
            r = @satisfactory.model.Extraction.rate;
            b = tExtraction.BASE;

            tc.verifyEqual(r(b.mk1, "impure"), 30,  "AbsTol", 1e-12);
            tc.verifyEqual(r(b.mk1, "normal"), 60,  "AbsTol", 1e-12);
            tc.verifyEqual(r(b.mk1, "pure"),   120, "AbsTol", 1e-12);

            tc.verifyEqual(r(b.mk2, "impure"), 60,  "AbsTol", 1e-12);
            tc.verifyEqual(r(b.mk2, "normal"), 120, "AbsTol", 1e-12);
            tc.verifyEqual(r(b.mk2, "pure"),   240, "AbsTol", 1e-12);

            tc.verifyEqual(r(b.mk3, "impure"), 120, "AbsTol", 1e-12);
            tc.verifyEqual(r(b.mk3, "normal"), 240, "AbsTol", 1e-12);
            tc.verifyEqual(r(b.mk3, "pure"),   480, "AbsTol", 1e-12);
        end

        function overclockScalesRate(tc)
            % Mk.3 auf reinem Node bei 250 %: 480 * 2.5 = 1200/min
            tc.verifyEqual(satisfactory.model.Extraction.rate(240, "pure", 250), 1200, ...
                "AbsTol", 1e-9);
        end

        function minerPowerMatchesWikiTable(tc)
            p = @satisfactory.model.Extraction.power;
            tc.verifyEqual(p(5,  50),  2.0,   "AbsTol", 0.05);
            tc.verifyEqual(p(15, 250), 50.4,  "AbsTol", 0.05);
            tc.verifyEqual(p(45, 200), 112.5, "AbsTol", 0.05);
            tc.verifyEqual(p(45, 250), 151.1, "AbsTol", 0.05);
        end

        function oilExtractorPowerMatchesWikiTable(tc)
            p = @satisfactory.model.Extraction.power;
            tc.verifyEqual(p(40, 25),  6.4,    "AbsTol", 0.02);
            tc.verifyEqual(p(40, 150), 68.37,  "AbsTol", 0.02);
            tc.verifyEqual(p(40, 250), 134.31, "AbsTol", 0.02);
        end

        function beltCapsThroughput(tc)
            % Mk.3 auf reinem Node = 480/min, Band Mk.3 traegt nur 270/min
            [eff, bottleneck] = satisfactory.model.Extraction.throughput(480, 270);
            tc.verifyEqual(eff, 270);
            tc.verifyTrue(bottleneck);

            [eff2, b2] = satisfactory.model.Extraction.throughput(480, 480);
            tc.verifyEqual(eff2, 480);
            tc.verifyFalse(b2);
        end

        function unknownPurityRejected(tc)
            tc.verifyError(@() satisfactory.model.Extraction.rate(60, "sehr rein"), ...
                "MATLAB:validators:mustBeMember");
        end
    end
end
