classdef tSomersloop < matlab.unittest.TestCase
    % Sollwerte aus docs/GAME_MECHANICS.md, Abschnitt 3.

    methods (Test)
        function outputFactorPerSlotCount(tc)
            f = @satisfactory.model.Somersloop.outputFactor;
            tc.verifyEqual(f(1, 1), 2.00, "AbsTol", 1e-12);   % Schmelze: +100 %
            tc.verifyEqual(f(1, 2), 1.50, "AbsTol", 1e-12);   % Assembler: +50 %
            tc.verifyEqual(f(1, 4), 1.25, "AbsTol", 1e-12);   % Fertiger: +25 %
            tc.verifyEqual(f(4, 4), 2.00, "AbsTol", 1e-12);
            tc.verifyEqual(f(0, 4), 1.00, "AbsTol", 1e-12);
        end

        function fullAmplificationQuadruplesPower(tc)
            tc.verifyEqual(satisfactory.model.Somersloop.powerFactor(1, 1), 4, "AbsTol", 1e-12);
            tc.verifyEqual(satisfactory.model.Somersloop.powerFactor(4, 4), 4, "AbsTol", 1e-12);
        end

        function noSlotsMeansNoChange(tc)
            tc.verifyEqual(satisfactory.model.Somersloop.outputFactor(0, 0), 1);
            tc.verifyEqual(satisfactory.model.Somersloop.powerFactor(0, 0), 1);
        end

        function tooManySloopsRejected(tc)
            tc.verifyError(@() satisfactory.model.Somersloop.outputFactor(2, 1), ...
                "satisfactory:somersloop:tooManySloops");
        end

        function combinedWithClock(tc)
            % Schmelze, 1 Sloop, 200 % Takt: 4 MW * 4 * 2.5 = 40 MW
            tc.verifyEqual(satisfactory.model.ClockSpeed.power(4, 200, 1, 1), 40, "AbsTol", 0.01);
        end
    end
end
