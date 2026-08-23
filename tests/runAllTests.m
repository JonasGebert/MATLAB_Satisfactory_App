% RUNALLTESTS  Fuehrt die gesamte Testsuite aus.
%   Aus der Repo-Wurzel:  run('tests/runAllTests.m')

thisDir = fileparts(mfilename("fullpath"));
run(fullfile(fileparts(thisDir), "scripts", "startup.m"));

import matlab.unittest.TestSuite
import matlab.unittest.TestRunner
import matlab.unittest.plugins.TestReportPlugin

suite  = TestSuite.fromFolder(thisDir);
runner = TestRunner.withTextOutput("OutputDetail", "Terse");
results = runner.run(suite);

disp(table(results));

if any([results.Failed])
    error("satisfactory:tests:failed", "%d von %d Tests fehlgeschlagen.", ...
        sum([results.Failed]), numel(results));
end

clear thisDir suite runner
